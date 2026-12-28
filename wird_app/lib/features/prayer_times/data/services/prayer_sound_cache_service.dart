import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../auth/data/datasources/auth_local_data_source.dart';
import '../models/azan_voices_catalog.dart';
import 'prayer_times_service.dart';

class PrayerSoundResolution {
  final String filePath;
  final String fallbackRawName;
  final String soundMode;

  const PrayerSoundResolution({
    required this.filePath,
    required this.fallbackRawName,
    required this.soundMode,
  });
}

/// Caches selected Adhan and Pre-Prayer audio files locally so native alarms
/// can play the user's chosen voice/Takbira reliably even offline.
class PrayerSoundCacheService {
  PrayerSoundCacheService._();
  static final PrayerSoundCacheService instance = PrayerSoundCacheService._();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 25),
      followRedirects: false,
      validateStatus: (status) => status != null && status >= 200 && status < 400,
    ),
  );
  final Map<String, Future<String?>> _inFlight = {};

  static const int _maxCacheTotalBytes = 100 * 1024 * 1024; // 100 MB LRU cap

  Future<bool> _isSafeLocalAudioPath(String rawPath) async {
    if (kIsWeb || rawPath.isEmpty) return false;
    try {
      final file = File(rawPath);
      if (!await file.exists() || await file.length() <= 1024) return false;
      final resolved = await file.resolveSymbolicLinks();
      final allowedRoots = <String>[];
      try {
        allowedRoots.add((await getApplicationSupportDirectory()).resolveSymbolicLinksSync());
      } catch (_) {}
      try {
        allowedRoots.add((await getTemporaryDirectory()).resolveSymbolicLinksSync());
      } catch (_) {}
      try {
        allowedRoots.add(Directory.systemTemp.resolveSymbolicLinksSync());
      } catch (_) {}
      return allowedRoots.any((root) => resolved.startsWith(root));
    } catch (_) {
      return false;
    }
  }

  Future<void> _evictLruIfNeeded(Directory dir) async {
    try {
      final files = <({File file, int size, DateTime modified})>[];
      int total = 0;
      await for (final entity in dir.list()) {
        if (entity is File && !entity.path.endsWith('.tmp')) {
          final stat = await entity.stat();
          total += stat.size;
          files.add((file: entity, size: stat.size, modified: stat.modified));
        }
      }
      if (total <= _maxCacheTotalBytes) return;
      files.sort((a, b) => a.modified.compareTo(b.modified));
      for (final entry in files) {
        if (total <= (_maxCacheTotalBytes * 0.8).round()) break;
        try {
          await entry.file.delete();
          total -= entry.size;
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<Map<String, String>?> _authHeadersForUrl(String url) async {
    final uri = Uri.tryParse(url);
    final configuredApiHost = Uri.tryParse(ApiEndpoints.defaultBaseUrl)?.host.toLowerCase();
    if (uri == null || configuredApiHost == null || configuredApiHost.isEmpty) return null;
    if (uri.host.toLowerCase() != configuredApiHost) return null;
    try {
      if (di.sl.isRegistered<AuthLocalDataSource>()) {
        final token = await di.sl<AuthLocalDataSource>().getSavedToken();
        if (token != null && token.isNotEmpty) {
          return {'Authorization': 'Bearer $token'};
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Directory> _getCacheDir() async {
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory('${supportDir.path}/prayer_sounds');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String?> _getCachedFileIfValid(String fileName) async {
    if (kIsWeb) return null;
    try {
      final dir = await _getCacheDir();
      final file = File('${dir.path}/$fileName');
      if (await file.exists() && await file.length() > 1024) {
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  static const int _maxAudioBytes = 15 * 1024 * 1024; // 15 MB cap

  bool _isAllowedAudioUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
      return false;
    }
    final host = uri.host.toLowerCase();
    final configuredApiHost = Uri.tryParse(ApiEndpoints.defaultBaseUrl)?.host.toLowerCase();
    final webHost = Uri.tryParse(ApiEndpoints.webBaseUrl)?.host.toLowerCase();

    if (host == 'raw.githubusercontent.com' ||
        host == 'github.com' ||
        host == 'archive.org' ||
        host.endsWith('.archive.org') ||
        (configuredApiHost != null && configuredApiHost.isNotEmpty && host == configuredApiHost) ||
        (webHost != null && webHost.isNotEmpty && (host == webHost || host.endsWith('.$webHost')))) {
      return true;
    }
    return false;
  }

  /// Deterministic 64-bit FNV-1a hex hash (stable across Dart isolates/runs).
  String _deterministicHexHash(String input) {
    final bytes = utf8.encode(input);
    // Split into two 32-bit FNV-1a lanes for JS/VM-safe deterministic 64-bit hex output
    int h1 = 0x811c9dc5;
    int h2 = 0x9e3779b9;
    for (int i = 0; i < bytes.length; i++) {
      final b = bytes[i];
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 ^= (b + i) & 0xff;
      h2 = (h2 * 0x01000193) & 0xffffffff;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<String?> _downloadAndCache(
    String url,
    String fileName, {
    Duration? timeout,
  }) async {
    if (kIsWeb) return null;
    final encodedUrl = Uri.encodeFull(url.trim());
    if (!_isAllowedAudioUrl(encodedUrl)) {
      if (kDebugMode) {
        debugPrint('[PrayerSoundCache] Blocked disallowed audio URL: $url');
      }
      return null;
    }

    final existing = await _getCachedFileIfValid(fileName);
    if (existing != null) return existing;

    final inflight = _inFlight[fileName];
    if (inflight != null) {
      return timeout != null
          ? inflight.timeout(timeout, onTimeout: () => null)
          : inflight;
    }

    final future = () async {
      final cancelToken = CancelToken();
      File? temp;
      try {
        final dir = await _getCacheDir();
        final target = File('${dir.path}/$fileName');
        temp = File('${dir.path}/$fileName.tmp');

        // Manually validate every redirect hop against _isAllowedAudioUrl (max 3 hops)
        String currentUrl = encodedUrl;
        Response<dynamic>? response;
        for (int hop = 0; hop < 4; hop++) {
          if (!_isAllowedAudioUrl(currentUrl)) return null;
          final headers = await _authHeadersForUrl(currentUrl);
          response = await _dio.download(
            currentUrl,
            temp.path,
            cancelToken: cancelToken,
            options: Options(headers: headers),
            onReceiveProgress: (received, total) {
              if (received > _maxAudioBytes || total > _maxAudioBytes) {
                if (!cancelToken.isCancelled) {
                  cancelToken.cancel('Audio exceeds 15MB limit');
                }
              }
            },
          );
          final status = response.statusCode ?? 0;
          if (status >= 300 && status < 400) {
            final location = response.headers.value('location');
            if (location == null || location.isEmpty) return null;
            final nextUri = Uri.parse(currentUrl).resolve(location);
            currentUrl = nextUri.toString();
            continue;
          }
          break;
        }

        if (response == null || (response.statusCode ?? 500) >= 300) {
          if (await temp.exists()) await temp.delete();
          return null;
        }

        if (await temp.exists()) {
          final size = await temp.length();
          if (size > 1024 && size <= _maxAudioBytes) {
            if (await target.exists()) {
              await target.delete();
            }
            await temp.rename(target.path);
            await _evictLruIfNeeded(dir);
            return target.path;
          }
          await temp.delete();
        }
      } catch (_) {
        try {
          if (temp != null && await temp.exists()) {
            await temp.delete();
          }
        } catch (_) {}
      }
      return null;
    }();

    _inFlight[fileName] = future;
    try {
      return timeout != null
          ? await future.timeout(timeout, onTimeout: () => null)
          : await future;
    } finally {
      _inFlight.remove(fileName);
    }
  }

  Future<String?> cacheRemoteCustomAudio(String url, String slot) async {
    if (url.isEmpty) return null;
    final safeSlot = slot.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final fileName = 'backend_custom_${safeSlot}_${_deterministicHexHash(url)}.audio';
    return _downloadAndCache(url, fileName);
  }

  Future<bool> isVoiceCached(AzanVoiceItem voice, {bool isFajr = false}) async {
    final url = isFajr ? (voice.fajrAudioUrl ?? voice.audioUrl) : voice.audioUrl;
    if (url == null || url.isEmpty) return true; // Bundled offline
    final fileName = isFajr ? 'fajr_azan_${voice.id}.mp3' : 'azan_${voice.id}.mp3';
    final path = await _getCachedFileIfValid(fileName);
    return path != null;
  }

  Future<bool> downloadVoice(AzanVoiceItem voice, {bool isFajr = false}) async {
    final url = isFajr ? (voice.fajrAudioUrl ?? voice.audioUrl) : voice.audioUrl;
    if (url == null || url.isEmpty) return true;
    final fileName = isFajr ? 'fajr_azan_${voice.id}.mp3' : 'azan_${voice.id}.mp3';
    final path = await _downloadAndCache(url, fileName);
    return path != null;
  }

  Future<PrayerSoundResolution> resolveAzanSound(
    PrayerTimesService service, {
    bool downloadIfMissing = true,
    Duration? timeout,
  }) async {
    final customPath = service.customAzanPath;
    if (customPath != null && await _isSafeLocalAudioPath(customPath)) {
      return PrayerSoundResolution(
        filePath: customPath,
        fallbackRawName: 'azan',
        soundMode: 'audio',
      );
    }

    final voice = AzanVoicesCatalog.findVoiceById(service.savedAzanVoice);
    String? cachedPath;
    if (voice.audioUrl != null && voice.audioUrl!.isNotEmpty) {
      final fileName = 'azan_${voice.id}.mp3';
      cachedPath = await _getCachedFileIfValid(fileName);
      if (cachedPath == null && downloadIfMissing) {
        cachedPath = await _downloadAndCache(voice.audioUrl!, fileName, timeout: timeout);
      }
    }

    return PrayerSoundResolution(
      filePath: cachedPath ?? '',
      fallbackRawName: voice.rawName,
      soundMode: 'audio',
    );
  }

  /// Resolves the dedicated Fajr Adhan ("الصلاة خير من النوم") sound configuration.
  Future<PrayerSoundResolution> resolveFajrAzanSound(
    PrayerTimesService service, {
    bool downloadIfMissing = true,
    Duration? timeout,
  }) async {
    if (!service.isFajrSpecialAzanEnabled) {
      return resolveAzanSound(
        service,
        downloadIfMissing: downloadIfMissing,
        timeout: timeout,
      );
    }
    final customFajrPath = service.customFajrAzanPath;
    if (customFajrPath != null && await _isSafeLocalAudioPath(customFajrPath)) {
      return PrayerSoundResolution(
        filePath: customFajrPath,
        fallbackRawName: 'azan',
        soundMode: 'audio',
      );
    }

    final voice = AzanVoicesCatalog.findVoiceById(service.savedFajrAzanVoice);
    final fajrUrl = voice.fajrAudioUrl ?? voice.audioUrl;
    String? cachedPath;
    if (fajrUrl != null && fajrUrl.isNotEmpty) {
      final fileName = 'fajr_azan_${voice.id}.mp3';
      cachedPath = await _getCachedFileIfValid(fileName);
      if (cachedPath == null && downloadIfMissing) {
        cachedPath = await _downloadAndCache(fajrUrl, fileName, timeout: timeout);
      }
    }

    return PrayerSoundResolution(
      filePath: cachedPath ?? '',
      fallbackRawName: voice.rawName,
      soundMode: 'audio',
    );
  }

  /// Resolves the dedicated Fajr Adhan ("الصلاة خير من النوم") local file path if enabled.
  Future<String> resolveFajrAzanSoundPath(
    PrayerTimesService service, {
    bool downloadIfMissing = true,
    Duration? timeout,
  }) async {
    if (!service.isFajrSpecialAzanEnabled) return '';
    final res = await resolveFajrAzanSound(
      service,
      downloadIfMissing: downloadIfMissing,
      timeout: timeout,
    );
    return res.filePath;
  }

  Future<PrayerSoundResolution> resolvePreSound(
    PrayerTimesService service, {
    bool downloadIfMissing = true,
    Duration? timeout,
  }) async {
    final customPath = service.customPreSoundPath;
    if (customPath != null && await _isSafeLocalAudioPath(customPath)) {
      return PrayerSoundResolution(
        filePath: customPath,
        fallbackRawName: 'quran_bismillah',
        soundMode: 'audio',
      );
    }

    final preSound = AzanVoicesCatalog.findPreSoundById(service.savedPreSound);
    if (preSound.rawName == 'prayer_name_voice') {
      return const PrayerSoundResolution(
        filePath: '',
        fallbackRawName: 'prayer_name_voice',
        soundMode: 'prayer_name_voice',
      );
    }
    if (preSound.rawName == 'system') {
      return const PrayerSoundResolution(
        filePath: '',
        fallbackRawName: 'system',
        soundMode: 'system',
      );
    }

    String? cachedPath;
    if (preSound.audioUrl != null && preSound.audioUrl!.isNotEmpty) {
      final fileName = 'pre_${preSound.id}.mp3';
      cachedPath = await _getCachedFileIfValid(fileName);
      if (cachedPath == null && downloadIfMissing) {
        cachedPath = await _downloadAndCache(preSound.audioUrl!, fileName, timeout: timeout);
      }
    }

    return PrayerSoundResolution(
      filePath: cachedPath ?? '',
      fallbackRawName: preSound.rawName,
      soundMode: 'audio',
    );
  }

  /// Resolves the dedicated Fajr Pre-Prayer alert sound (defaults to 'fajr_dedicated' -> res/raw/fagr.mp3).
  Future<PrayerSoundResolution> resolveFajrPreSound(
    PrayerTimesService service, {
    bool downloadIfMissing = true,
    Duration? timeout,
  }) async {
    final customFajrPrePath = service.customFajrPreSoundPath;
    if (customFajrPrePath != null && await _isSafeLocalAudioPath(customFajrPrePath)) {
      return PrayerSoundResolution(
        filePath: customFajrPrePath,
        fallbackRawName: 'fagr',
        soundMode: 'audio',
      );
    }

    final preSound = AzanVoicesCatalog.findPreSoundById(service.savedFajrPreSound);
    if (preSound.rawName == 'prayer_name_voice') {
      return const PrayerSoundResolution(
        filePath: '',
        fallbackRawName: 'prayer_name_voice',
        soundMode: 'prayer_name_voice',
      );
    }
    if (preSound.rawName == 'system') {
      return const PrayerSoundResolution(
        filePath: '',
        fallbackRawName: 'system',
        soundMode: 'system',
      );
    }

    String? cachedPath;
    if (preSound.audioUrl != null && preSound.audioUrl!.isNotEmpty) {
      final fileName = 'pre_${preSound.id}.mp3';
      cachedPath = await _getCachedFileIfValid(fileName);
      if (cachedPath == null && downloadIfMissing) {
        cachedPath = await _downloadAndCache(preSound.audioUrl!, fileName, timeout: timeout);
      }
    }

    return PrayerSoundResolution(
      filePath: cachedPath ?? '',
      fallbackRawName: preSound.rawName,
      soundMode: 'audio',
    );
  }
}
