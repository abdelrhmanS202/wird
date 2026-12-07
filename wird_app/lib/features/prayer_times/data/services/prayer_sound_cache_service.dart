import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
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
    ),
  );
  final Map<String, Future<String?>> _inFlight = {};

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

  Future<String?> _downloadAndCache(
    String url,
    String fileName, {
    Duration? timeout,
  }) async {
    if (kIsWeb) return null;
    final existing = await _getCachedFileIfValid(fileName);
    if (existing != null) return existing;

    final inflight = _inFlight[fileName];
    if (inflight != null) {
      return timeout != null
          ? inflight.timeout(timeout, onTimeout: () => null)
          : inflight;
    }

    final encodedUrl = Uri.encodeFull(url);

    final future = () async {
      try {
        final dir = await _getCacheDir();
        final target = File('${dir.path}/$fileName');
        final temp = File('${dir.path}/$fileName.tmp');
        await _dio.download(encodedUrl, temp.path);
        if (await temp.exists() && await temp.length() > 1024) {
          if (await target.exists()) {
            await target.delete();
          }
          await temp.rename(target.path);
          return target.path;
        }
        if (await temp.exists()) {
          await temp.delete();
        }
      } catch (_) {}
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
    final fileName = 'backend_custom_${slot}_${url.hashCode.abs()}.audio';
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
    if (customPath != null && customPath.isNotEmpty) {
      final f = File(customPath);
      if (await f.exists() && await f.length() > 1024) {
        return PrayerSoundResolution(
          filePath: customPath,
          fallbackRawName: 'azan',
          soundMode: 'audio',
        );
      }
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
    if (customFajrPath != null && customFajrPath.isNotEmpty) {
      final f = File(customFajrPath);
      if (await f.exists() && await f.length() > 1024) {
        return PrayerSoundResolution(
          filePath: customFajrPath,
          fallbackRawName: 'azan',
          soundMode: 'audio',
        );
      }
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
    if (customPath != null && customPath.isNotEmpty) {
      final f = File(customPath);
      if (await f.exists() && await f.length() > 1024) {
        return PrayerSoundResolution(
          filePath: customPath,
          fallbackRawName: 'quran_bismillah',
          soundMode: 'audio',
        );
      }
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
    if (customFajrPrePath != null && customFajrPrePath.isNotEmpty) {
      final f = File(customFajrPrePath);
      if (await f.exists() && await f.length() > 1024) {
        return PrayerSoundResolution(
          filePath: customFajrPrePath,
          fallbackRawName: 'fagr',
          soundMode: 'audio',
        );
      }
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
