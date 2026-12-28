import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../auth/data/datasources/auth_local_data_source.dart';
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
  static const int _minSpeechBytes = 16000; // 0.5s minimum speech (captures short Ayahs)
  static const int _maxChunkBytes = 160000; // 5.0s max continuous chunk (avoids mid-word cuts)
  static const int _silenceChunksToFlush = 7; // ~560ms pause triggers flush
  static const double _speechRmsThreshold = 0.012;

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

  /// Clears the accumulated transcript and buffered audio (e.g. on page turn, ayah change, or mismatch).
  void resetTranscript() {
    _accumulatedTranscript = '';
    _speechBuffer.clear();
    _preSpeechRoll.clear();
    _inSpeech = false;
    _silentChunks = 0;
    _peakRmsInBuffer = 0.0;
  }

  bool get isListening => _isListening;
  bool get hasApiKey => kDebugMode && _apiKey.isNotEmpty;
  bool get _useDirectGroq => kDebugMode && _apiKey.isNotEmpty;
  String get _activeEndpoint => _useDirectGroq
      ? _groqEndpoint
      : '${ApiEndpoints.defaultBaseUrl}${ApiEndpoints.quranTranscribe}';

  /// Checks whether the device currently has active internet connectivity.
  Future<bool> hasInternetConnection() async {
    try {
      final host = Uri.parse(_activeEndpoint).host;
      final result = await InternetAddress.lookup(host)
          .timeout(const Duration(seconds: 4));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> startListening({
    required Function(String recognizedWords) onResult,
    String? Function()? getPrompt,
    void Function(String message)? onError,
  }) async {
    debugPrint('[QuranGroq] === startListening() called ===');
    await stopListening();

    debugPrint('[QuranGroq] mode=${_useDirectGroq ? "direct-groq" : "backend-proxy"} endpoint=$_activeEndpoint');

    final hasNet = await hasInternetConnection();
    debugPrint('[QuranGroq] hasInternetConnection=$hasNet');
    if (!hasNet) {
      debugPrint('[QuranGroq] ABORT: No internet connection');
      onError?.call('التسميع يتطلب اتصالاً بالإنترنت، يرجى تشغيل الإنترنت والمحاولة مرة أخرى');
      return false;
    }

    try {
      bool hasPerm = await _recorder.hasPermission();
      debugPrint('[QuranGroq] initial mic permission=$hasPerm');
      if (!hasPerm) {
        await ProtectionNativeDataSourceImpl().requestMicrophonePermission();
        hasPerm = await _recorder.hasPermission();
        debugPrint('[QuranGroq] post-request mic permission=$hasPerm');
      }
      if (!hasPerm) {
        debugPrint('[QuranGroq] ABORT: Microphone permission denied');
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
      int chunkCount = 0;
      debugPrint('[QuranGroq] Mic stream started (sid=$sid)');

      _audioSub = stream.listen(
        (chunk) {
          if (!_isListening || sid != _sessionId || chunk.isEmpty) return;
          chunkCount++;
          _processPcmChunk(
            chunk,
            sid: sid,
            chunkCount: chunkCount,
            onResult: onResult,
            getPrompt: getPrompt,
            onError: onError,
          );
        },
        onError: (Object e) {
          debugPrint('[QuranGroq] Mic stream error: $e');
        },
        onDone: () {
          debugPrint('[QuranGroq] Mic stream closed (sid=$sid)');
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
    required int chunkCount,
    required Function(String recognizedWords) onResult,
    String? Function()? getPrompt,
    void Function(String message)? onError,
  }) {
    final rms = _computeRms(chunk);
    if (chunkCount <= 3 || chunkCount % 25 == 0) {
      debugPrint('[QuranGroq][Mic] chunk #$chunkCount bytes=${chunk.length} rms=${rms.toStringAsFixed(4)} '
          'inSpeech=$_inSpeech silent=$_silentChunks bufBytes=${_speechBuffer.length}');
    }

    if (rms >= _speechRmsThreshold) {
      if (!_inSpeech) {
        debugPrint('[QuranGroq][VAD] Speech START (rms=${rms.toStringAsFixed(4)})');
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
          debugPrint('[QuranGroq][VAD] Silence flush (${_speechBuffer.length} bytes)');
          _flushBuffer(sid: sid, onResult: onResult, getPrompt: getPrompt, onError: onError);
        }
      } else {
        if (_preSpeechRoll.length >= 3) {
          _preSpeechRoll.removeFirst();
        }
        _preSpeechRoll.addLast(chunk);
      }
    }

    if (_inSpeech && _speechBuffer.length >= _maxChunkBytes) {
      debugPrint('[QuranGroq][VAD] Max chunk flush (${_speechBuffer.length} bytes)');
      _flushBuffer(sid: sid, onResult: onResult, getPrompt: getPrompt, onError: onError);
    }
  }

  void _flushBuffer({
    required int sid,
    required Function(String recognizedWords) onResult,
    String? Function()? getPrompt,
    void Function(String message)? onError,
  }) {
    if (_speechBuffer.length < _minSpeechBytes || _peakRmsInBuffer < _speechRmsThreshold) {
      if (kDebugMode) {
        debugPrint('[QuranGroq][VAD] Dropped short/quiet buffer: bytes=${_speechBuffer.length} peakRms=${_peakRmsInBuffer.toStringAsFixed(4)}');
      }
      _speechBuffer.clear();
      _inSpeech = false;
      _silentChunks = 0;
      _peakRmsInBuffer = 0.0;
      return;
    }

    final pcmBytes = Uint8List.fromList(_speechBuffer);
    final peakRms = _peakRmsInBuffer;
    _speechBuffer.clear();
    _inSpeech = false;
    _silentChunks = 0;
    _peakRmsInBuffer = 0.0;

    final wavBytes = _wrapPcmAsWav(pcmBytes);
    final prompt = getPrompt?.call();
    if (kDebugMode) {
      debugPrint('[QuranGroq][Upload] Queuing wav=${wavBytes.length} bytes (${(pcmBytes.length / _bytesPerSec).toStringAsFixed(2)}s, peakRms=${peakRms.toStringAsFixed(4)})');
    }

    _uploadQueue = _uploadQueue.then((_) async {
      if (!_isListening || sid != _sessionId) return;
      await _transcribeChunk(
        wavBytes,
        sid: sid,
        prompt: prompt,
        onResult: onResult,
        onError: onError,
      );
    });
  }

  Future<void> _transcribeChunk(
    Uint8List wavBytes, {
    required int sid,
    String? prompt,
    required Function(String recognizedWords) onResult,
    void Function(String message)? onError,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(wavBytes, filename: 'ayah.wav'),
        if (_useDirectGroq) ...{
          'model': _model,
          'language': 'ar',
          'response_format': 'json',
          'temperature': '0',
        },
        if (prompt != null && prompt.isNotEmpty) 'prompt': prompt,
      });

      String? bearerToken;
      if (_useDirectGroq) {
        bearerToken = _apiKey;
      } else {
        try {
          bearerToken = await di.sl<AuthLocalDataSource>().getSavedToken();
        } catch (_) {}
      }

      if (!_useDirectGroq && (bearerToken == null || bearerToken.isEmpty)) {
        onError?.call('يرجى تسجيل الدخول لاستخدام ميزة التسميع الصوتي');
        return;
      }

      final sw = Stopwatch()..start();
      Map<String, dynamic>? responseData;
      if (!_useDirectGroq && di.sl.isRegistered<ApiConsumer>()) {
        final consumer = di.sl<ApiConsumer>();
        final res = await consumer.postMultipart(
          ApiEndpoints.quranTranscribe,
          formData: formData,
          headers: (bearerToken != null && bearerToken.isNotEmpty)
              ? {'Authorization': 'Bearer $bearerToken'}
              : null,
        );
        if (res is Map<String, dynamic>) {
          responseData = res;
        } else if (res is Map) {
          responseData = Map<String, dynamic>.from(res);
        }
      } else {
        final response = await _dio.post<Map<String, dynamic>>(
          _activeEndpoint,
          data: formData,
          options: Options(
            headers: {
              if (bearerToken != null && bearerToken.isNotEmpty)
                'Authorization': 'Bearer $bearerToken',
            },
          ),
        );
        responseData = response.data;
      }
      sw.stop();

      if (!_isListening || sid != _sessionId) return;

      final text = (responseData?['text']?.toString() ?? '').trim();
      if (kDebugMode) {
        debugPrint('[QuranGroq] (${sw.elapsedMilliseconds}ms) -> "$text"');
      }

      if (text.isEmpty || _isLikelyNoiseHallucination(text)) {
        if (kDebugMode) {
          debugPrint('[QuranGroq] Filtered empty/hallucination text: "$text"');
        }
        return;
      }

      // Avoid echoing a single trailing word from the previous chunk
      final newWords = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      if (newWords.length == 1 && _accumulatedTranscript.isNotEmpty) {
        final prevWords = _accumulatedTranscript.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
        if (prevWords.isNotEmpty && prevWords.last == newWords.first) {
          if (kDebugMode) {
            debugPrint('[QuranGroq] Ignored duplicate trailing word: "${newWords.first}"');
          }
          return;
        }
      }

      _accumulatedTranscript = _accumulatedTranscript.isEmpty
          ? text
          : '$_accumulatedTranscript $text';
      onResult(_accumulatedTranscript);
    } on NetworkException {
      if (!_isListening || sid != _sessionId) return;
      onError?.call('انقطع الاتصال بالإنترنت أثناء التسميع');
    } on ServerException catch (e) {
      if (!_isListening || sid != _sessionId) return;
      final code = e.statusCode;
      if (code == 401 || code == 403) {
        onError?.call('انتهت صلاحية الجلسة، يرجى إعادة تسجيل الدخول لاستخدام ميزة التسميع');
      } else if (code == 404 || code == 503) {
        onError?.call('خدمة التسميع غير متاحة حالياً، يرجى المحاولة لاحقاً');
      } else {
        onError?.call('تعذر إتمام التسميع حالياً، يرجى المحاولة مرة أخرى');
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('[QuranGroq] Transcription DioException: status=${e.response?.statusCode} msg=${e.message}');
      }
      if (!_isListening || sid != _sessionId) return;
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        if (_useDirectGroq) {
          onError?.call('تعذر التسميع: مفتاح Groq API غير صالح أو منتهي');
        } else {
          onError?.call('انتهت صلاحية الجلسة، يرجى إعادة تسجيل الدخول لاستخدام ميزة التسميع');
        }
      } else if (status == 404 || status == 503) {
        onError?.call('خدمة التسميع على السيرفر غير مفعّلة بعد، يرجى رفع تحديث السيرفر');
      } else if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        onError?.call('انقطع الاتصال بالإنترنت أثناء التسميع');
      }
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
    // Do not dispose singleton _recorder on screen exit; only stop active stream cleanly
    stopListening();
  }
}
