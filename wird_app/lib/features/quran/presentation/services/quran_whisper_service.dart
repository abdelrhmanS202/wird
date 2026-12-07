import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:whisper_ggml/whisper_ggml.dart';
import '../../../protection/data/datasources/protection_native_data_source.dart';

/// On-device offline Quranic Whisper ASR service powered by whisper.cpp (whisper_ggml)
/// and the specialized `tarteel-ai/whisper-tiny-ar-quran` GGML model.
class QuranWhisperService {
  static final QuranWhisperService instance = QuranWhisperService._internal();
  factory QuranWhisperService() => instance;
  QuranWhisperService._internal();

  static const String _modelFileName = 'ggml-tiny-quran-mawaqeeti.bin';
  static const List<String> _legacyModelFileNames = [
    'ggml-base-quran-q5_1.bin',
    'ggml-tiny-quran-q8_0.bin',
  ];
  static const String _primaryModelUrl =
      'https://huggingface.co/zobeer269/mawaqeeti-whisper-tiny-ar-quran/resolve/main/ggml-model.bin';
  static const String _fallbackModelUrl =
      'https://huggingface.co/ram-a-dhan/tarteel-whisper-quran-ggml/resolve/main/tarteel-ai-whisper-tiny-ar-quran-ggml-q8_0.bin';
  static const int _minValidModelBytes = 25 * 1024 * 1024; // >25 MB

  final AudioRecorder _recorder = AudioRecorder();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 5),
      followRedirects: true,
    ),
  );

  final ValueNotifier<bool> isDownloadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<double> downloadProgressNotifier = ValueNotifier<double>(0.0);

  WhisperLiveSession? _liveSession;
  StreamSubscription<String>? _partialsSub;
  bool _isListening = false;
  Future<String?>? _inFlightDownload;

  bool get isListening => _isListening;

  // DEBUG capture of raw mic audio (max 60s) for diagnosing recognition quality
  static const int _maxDebugPcmBytes = 60 * 32000;
  final BytesBuilder _debugPcm = BytesBuilder(copy: true);
  final Stopwatch _sessionClock = Stopwatch();

  Future<File> _getModelFile() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory('${supportDir.path}/quran_models');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/$_modelFileName');
  }

  Future<bool> isModelDownloaded() async {
    try {
      final file = await _getModelFile();
      return await file.exists() && await file.length() > _minValidModelBytes;
    } catch (_) {
      return false;
    }
  }

  /// Downloads the quantized Quranic Whisper GGML model (~59 MB) once on demand.
  Future<String?> ensureModelDownloaded({
    void Function(double progress)? onProgress,
  }) async {
    final file = await _getModelFile();
    if (await file.exists() && await file.length() > _minValidModelBytes) {
      return file.path;
    }

    if (_inFlightDownload != null) {
      return _inFlightDownload;
    }

    final future = () async {
      isDownloadingNotifier.value = true;
      downloadProgressNotifier.value = 0.0;
      final tempFile = File('${file.path}.tmp');

      for (final url in const [_primaryModelUrl, _fallbackModelUrl]) {
        try {
          if (await tempFile.exists()) await tempFile.delete();
          await _dio.download(
            url,
            tempFile.path,
            onReceiveProgress: (received, total) {
              if (total > 0) {
                final p = (received / total).clamp(0.0, 1.0);
                downloadProgressNotifier.value = p;
                onProgress?.call(p);
              }
            },
          );
          if (await tempFile.exists() && await tempFile.length() > _minValidModelBytes) {
            if (await file.exists()) await file.delete();
            await tempFile.rename(file.path);
            // Clean up previously used model files to free storage
            for (final name in _legacyModelFileNames) {
              try {
                final legacy = File('${file.parent.path}/$name');
                if (await legacy.exists()) await legacy.delete();
              } catch (_) {}
            }
            debugPrint('[QuranWhisper] Model downloaded from $url (${await file.length()} bytes)');
            downloadProgressNotifier.value = 1.0;
            onProgress?.call(1.0);
            return file.path;
          }
        } catch (e) {
          debugPrint('[QuranWhisper] Download failed for $url: $e');
          try {
            if (await tempFile.exists()) await tempFile.delete();
          } catch (_) {}
        }
      }
      return null;
    }();

    _inFlightDownload = future;
    try {
      return await future;
    } finally {
      _inFlightDownload = null;
      isDownloadingNotifier.value = false;
    }
  }

  Future<bool> startListening({
    required Function(String recognizedWords) onResult,
    String? initialPrompt,
  }) async {
    await stopListening();

    final modelFile = await _getModelFile();
    if (!await modelFile.exists() || await modelFile.length() <= _minValidModelBytes) {
      debugPrint('[QuranWhisper] Model not found at ${modelFile.path}');
      return false;
    }

    try {
      bool hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        await ProtectionNativeDataSourceImpl().requestMicrophonePermission();
        hasPerm = await _recorder.hasPermission();
      }
      if (!hasPerm) {
        debugPrint('[QuranWhisper] Microphone permission denied');
        return false;
      }

      final rawStream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      int chunkCount = 0;
      _debugPcm.clear();
      _sessionClock
        ..reset()
        ..start();
      double windowPeakRms = 0.0;
      final pcmStream = rawStream.map((chunk) {
        chunkCount++;
        if (_debugPcm.length < _maxDebugPcmBytes) {
          _debugPcm.add(chunk);
        }
        final rms = _computeRms(chunk);
        if (rms > windowPeakRms) windowPeakRms = rms;
        if (chunkCount <= 3 || chunkCount % 50 == 0) {
          debugPrint('[QuranWhisper][Mic] chunk #$chunkCount bytes=${chunk.length} '
              't=${_sessionClock.elapsedMilliseconds}ms peakRms=${windowPeakRms.toStringAsFixed(4)}');
          windowPeakRms = 0.0;
        }
        return chunk;
      });

      debugPrint('[QuranWhisper] Starting live session (mawaqeeti-tiny, 6 threads) model=${modelFile.path} (${await modelFile.length()} bytes)');
      final session = await startWhisperLiveSession(
        modelPath: modelFile.path,
        lang: 'ar',
        initialPrompt: initialPrompt,
        suppressNonSpeechTokens: true,
        keepModelLoaded: true,
        threads: 6,
        gateRmsMin: 0.0025,
        gateVoiceRatio: 2.2,
        gateNoiseFloorCap: 0.012,
      );
      pcmStream.listen(
        session.feed,
        onDone: session.stop,
        onError: (Object e) {
          debugPrint('[QuranWhisper] audio stream error: $e');
          session.stop();
        },
      );
      debugPrint('[QuranWhisper] Live session started OK!');

      _liveSession = session;
      _isListening = true;

      _partialsSub = session.partials.listen(
        (text) {
          final cleaned = text
              .replaceAll(RegExp(r'\[[^\]]*\]|\([^\)]*\)'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          debugPrint('[QuranWhisper][Partial] t=${_sessionClock.elapsedMilliseconds}ms "$cleaned"');
          if (_isListening && cleaned.isNotEmpty) {
            onResult(cleaned);
          }
        },
        onError: (Object e) {
          debugPrint('[QuranWhisper] Live stream error: $e');
        },
        onDone: () {
          debugPrint('[QuranWhisper] Live stream closed');
        },
      );

      return true;
    } catch (e) {
      debugPrint('[QuranWhisper] startListening error: $e');
      await stopListening();
      return false;
    }
  }

  Future<void> stopListening() async {
    _isListening = false;
    await _partialsSub?.cancel();
    _partialsSub = null;

    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}

    final session = _liveSession;
    _liveSession = null;
    if (session != null) {
      try {
        final finalText = await session.stop();
        debugPrint('[QuranWhisper][Final] "$finalText"');
      } catch (_) {}
      await _writeDebugWav();
    }
  }

  /// DEBUG: saves the last session's raw mic audio so it can be pulled with
  /// `adb shell run-as com.wird.app.wird_app cat files/quran_debug/last_session.wav`.
  Future<void> _writeDebugWav() async {
    if (_debugPcm.isEmpty) return;
    try {
      final pcm = _debugPcm.takeBytes();
      final supportDir = await getApplicationSupportDirectory();
      final dir = Directory('${supportDir.path}/quran_debug');
      if (!await dir.exists()) await dir.create(recursive: true);
      final file = File('${dir.path}/last_session.wav');

      final header = ByteData(44);
      void writeAscii(int offset, String s) {
        for (int i = 0; i < s.length; i++) {
          header.setUint8(offset + i, s.codeUnitAt(i));
        }
      }

      writeAscii(0, 'RIFF');
      header.setUint32(4, 36 + pcm.length, Endian.little);
      writeAscii(8, 'WAVE');
      writeAscii(12, 'fmt ');
      header.setUint32(16, 16, Endian.little);
      header.setUint16(20, 1, Endian.little); // PCM
      header.setUint16(22, 1, Endian.little); // mono
      header.setUint32(24, 16000, Endian.little);
      header.setUint32(28, 32000, Endian.little);
      header.setUint16(32, 2, Endian.little);
      header.setUint16(34, 16, Endian.little);
      writeAscii(36, 'data');
      header.setUint32(40, pcm.length, Endian.little);

      await file.writeAsBytes([...header.buffer.asUint8List(), ...pcm], flush: true);
      debugPrint('[QuranWhisper] Debug WAV saved: ${file.path} (${pcm.length ~/ 32000}s)');
    } catch (e) {
      debugPrint('[QuranWhisper] Debug WAV save failed: $e');
    }
  }

  double _computeRms(Uint8List bytes) {
    final n = bytes.length ~/ 2;
    if (n == 0) return 0.0;
    final data = ByteData.sublistView(bytes);
    double sum = 0.0;
    for (int i = 0; i < n; i++) {
      final s = data.getInt16(i * 2, Endian.little) / 32768.0;
      sum += s * s;
    }
    return sqrt(sum / n);
  }

  void dispose() {
    stopListening();
    _recorder.dispose();
  }
}
