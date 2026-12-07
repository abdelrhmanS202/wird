import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import '../../../protection/data/datasources/protection_native_data_source.dart';

/// Real-time Quranic ASR service using Groq's ultra-fast `whisper-large-v3-turbo`
/// with local Voice Activity Detection (VAD) and dynamic Quranic context prompting.
class QuranGroqWhisperService {
  static final QuranGroqWhisperService instance = QuranGroqWhisperService._internal();
  factory QuranGroqWhisperService() => instance;
  QuranGroqWhisperService._internal();

  static const String _groqEndpoint = 'https://api.groq.com/openai/v1/audio/transcriptions';
  static const String _apiKey = String.fromEnvironment('GROQ_API_KEY');
  static const String _model = 'whisper-large-v3-turbo';

  // Audio format: 16kHz, 16-bit, mono = 32,000 bytes/sec
  static const int _sampleRate = 16000;
  static const int _bytesPerSec = _sampleRate * 2;
  static const int _minSpeechBytes = 22400; // 0.7s minimum speech
  static const int _maxChunkBytes = 160000; // 5.0s max continuous chunk (avoids mid-word cuts)
  static const int _silenceChunksToFlush = 7; // ~560ms pause triggers flush
  static const double _speechRmsThreshold = 0.018;

  final AudioRecorder _recorder = AudioRecorder();
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
    ),
  );

  StreamSubscription<Uint8List>? _audioSub;
  bool _isListening = false;
  int _sessionId = 0;

  final List<int> _speechBuffer = [];
  final ListQueue<Uint8List> _preSpeechRoll = ListQueue<Uint8List>(3);
  bool _inSpeech = false;
  int _silentChunks = 0;
  double _peakRmsInBuffer = 0.0;

  String _accumulatedTranscript = '';
  Future<void> _uploadQueue = Future.value();

  bool get isListening => _isListening;

  Future<bool> startListening({
    required Function(String recognizedWords) onResult,
    String Function()? getPrompt,
  }) async {
    await stopListening();

    try {
      bool hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        await ProtectionNativeDataSourceImpl().requestMicrophonePermission();
        hasPerm = await _recorder.hasPermission();
      }
      if (!hasPerm) {
        debugPrint('[QuranGroq] Microphone permission denied');
        return false;
      }

      final sid = ++_sessionId;
      _accumulatedTranscript = '';
      _speechBuffer.clear();
      _preSpeechRoll.clear();
      _inSpeech = false;
      _silentChunks = 0;
      _peakRmsInBuffer = 0.0;
      _uploadQueue = Future.value();

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _sampleRate,
          numChannels: 1,
        ),
      );

      _isListening = true;
      debugPrint('[QuranGroq] Mic stream started (sid=$sid)');

      _audioSub = stream.listen(
        (chunk) {
          if (!_isListening || sid != _sessionId || chunk.isEmpty) return;
          _processPcmChunk(
            chunk,
            sid: sid,
            onResult: onResult,
            getPrompt: getPrompt,
          );
        },
        onError: (Object e) {
          debugPrint('[QuranGroq] Mic stream error: $e');
        },
      );

      return true;
    } catch (e) {
      debugPrint('[QuranGroq] startListening error: $e');
      await stopListening();
      return false;
    }
  }

  void _processPcmChunk(
    Uint8List chunk, {
    required int sid,
    required Function(String recognizedWords) onResult,
    String Function()? getPrompt,
  }) {
    final rms = _computeRms(chunk);

    if (rms >= _speechRmsThreshold) {
      if (!_inSpeech) {
        _inSpeech = true;
        for (final pre in _preSpeechRoll) {
          _speechBuffer.addAll(pre);
        }
        _preSpeechRoll.clear();
      }
      _silentChunks = 0;
      _speechBuffer.addAll(chunk);
      if (rms > _peakRmsInBuffer) _peakRmsInBuffer = rms;
    } else {
      if (_inSpeech) {
        _silentChunks++;
        _speechBuffer.addAll(chunk);
        if (_silentChunks >= _silenceChunksToFlush) {
          _flushBuffer(sid: sid, onResult: onResult, getPrompt: getPrompt);
        }
      } else {
        if (_preSpeechRoll.length >= 3) {
          _preSpeechRoll.removeFirst();
        }
        _preSpeechRoll.addLast(chunk);
      }
    }

    if (_inSpeech && _speechBuffer.length >= _maxChunkBytes) {
      _flushBuffer(sid: sid, onResult: onResult, getPrompt: getPrompt);
    }
  }

  void _flushBuffer({
    required int sid,
    required Function(String recognizedWords) onResult,
    String Function()? getPrompt,
  }) {
    if (_speechBuffer.length < _minSpeechBytes || _peakRmsInBuffer < _speechRmsThreshold) {
      _speechBuffer.clear();
      _inSpeech = false;
      _silentChunks = 0;
      _peakRmsInBuffer = 0.0;
      return;
    }

    final pcmBytes = Uint8List.fromList(_speechBuffer);
    _speechBuffer.clear();
    _inSpeech = false;
    _silentChunks = 0;
    _peakRmsInBuffer = 0.0;

    final wavBytes = _wrapPcmAsWav(pcmBytes);
    final prompt = getPrompt?.call();

    _uploadQueue = _uploadQueue.then((_) async {
      if (!_isListening || sid != _sessionId) return;
      await _transcribeChunk(
        wavBytes,
        sid: sid,
        prompt: prompt,
        onResult: onResult,
      );
    });
  }

  Future<void> _transcribeChunk(
    Uint8List wavBytes, {
    required int sid,
    String? prompt,
    required Function(String recognizedWords) onResult,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(wavBytes, filename: 'ayah.wav'),
        'model': _model,
        'language': 'ar',
        'response_format': 'json',
        'temperature': '0',
        if (prompt != null && prompt.isNotEmpty) 'prompt': prompt,
      });

      final sw = Stopwatch()..start();
      final response = await _dio.post<Map<String, dynamic>>(
        _groqEndpoint,
        data: formData,
        options: Options(
          headers: {'Authorization': 'Bearer $_apiKey'},
        ),
      );
      sw.stop();

      if (!_isListening || sid != _sessionId) return;

      final text = (response.data?['text']?.toString() ?? '').trim();
      debugPrint('[QuranGroq] (${sw.elapsedMilliseconds}ms) -> "$text"');

      if (text.isEmpty || _isLikelyNoiseHallucination(text)) return;

      // Avoid echoing a single trailing word from the previous chunk
      final newWords = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      if (newWords.length == 1 && _accumulatedTranscript.isNotEmpty) {
        final prevWords = _accumulatedTranscript.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        if (prevWords.isNotEmpty && prevWords.last == newWords.first) {
          debugPrint('[QuranGroq] Ignored duplicate trailing word: "${newWords.first}"');
          return;
        }
      }

      _accumulatedTranscript = _accumulatedTranscript.isEmpty
          ? text
          : '$_accumulatedTranscript $text';
      onResult(_accumulatedTranscript);
    } catch (e) {
      debugPrint('[QuranGroq] Transcription error: $e');
    }
  }

  bool _isLikelyNoiseHallucination(String text) {
    final cleaned = text.replaceAll(RegExp(r'[\s\.\،\؟\!\-]+'), '');
    if (cleaned.length < 2) return true;
    const hallucinations = {
      'شكرا',
      'شكراً',
      'اشتركوافيالقناة',
      'ترجمة',
      'سبحانالله',
      'اي',
      'ايه',
      'اه',
      'أه',
      'يعني',
    };
    return hallucinations.contains(cleaned);
  }

  double _computeRms(Uint8List pcmBytes) {
    final int sampleCount = pcmBytes.length ~/ 2;
    if (sampleCount == 0) return 0.0;
    final byteData = ByteData.sublistView(pcmBytes);
    double sumSq = 0.0;
    for (int i = 0; i < sampleCount; i++) {
      final sample = byteData.getInt16(i * 2, Endian.little) / 32768.0;
      sumSq += sample * sample;
    }
    return sqrt(sumSq / sampleCount);
  }

  Uint8List _wrapPcmAsWav(Uint8List pcmBytes) {
    final int dataLen = pcmBytes.length;
    final int fileLen = 36 + dataLen;
    final header = ByteData(44);

    // "RIFF"
    header.setUint8(0, 0x52);
    header.setUint8(1, 0x49);
    header.setUint8(2, 0x46);
    header.setUint8(3, 0x46);
    header.setUint32(4, fileLen, Endian.little);
    // "WAVE"
    header.setUint8(8, 0x57);
    header.setUint8(9, 0x41);
    header.setUint8(10, 0x56);
    header.setUint8(11, 0x45);
    // "fmt "
    header.setUint8(12, 0x66);
    header.setUint8(13, 0x6D);
    header.setUint8(14, 0x74);
    header.setUint8(15, 0x20);
    header.setUint32(16, 16, Endian.little); // PCM chunk size
    header.setUint16(20, 1, Endian.little); // PCM format
    header.setUint16(22, 1, Endian.little); // Mono
    header.setUint32(24, _sampleRate, Endian.little);
    header.setUint32(28, _bytesPerSec, Endian.little);
    header.setUint16(32, 2, Endian.little); // Block align
    header.setUint16(34, 16, Endian.little); // Bits per sample
    // "data"
    header.setUint8(36, 0x64);
    header.setUint8(37, 0x61);
    header.setUint8(38, 0x74);
    header.setUint8(39, 0x61);
    header.setUint32(40, dataLen, Endian.little);

    final out = Uint8List(44 + dataLen);
    out.setRange(0, 44, header.buffer.asUint8List());
    out.setRange(44, 44 + dataLen, pcmBytes);
    return out;
  }

  Future<void> stopListening() async {
    _isListening = false;
    _sessionId++;
    await _audioSub?.cancel();
    _audioSub = null;
    _speechBuffer.clear();
    _preSpeechRoll.clear();
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } catch (_) {}
  }

  void dispose() {
    stopListening();
    _recorder.dispose();
  }
}
