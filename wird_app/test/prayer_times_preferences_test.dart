import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/core/network/api_consumer.dart';
import 'package:wird_app/features/prayer_times/data/models/azan_voices_catalog.dart';
import 'package:wird_app/features/prayer_times/data/services/prayer_sound_cache_service.dart';
import 'package:wird_app/features/prayer_times/data/services/prayer_times_service.dart';

class _FakeApiConsumer implements ApiConsumer {
  Map<String, dynamic> serverSettings = {
    'azan_voice': 'refaat',
    'pre_prayer_sound': 'wudu_water',
    'azan_enabled': false,
    'pre_alert_enabled': true,
    'ring_on_silent': true,
    'flip_to_silence': true,
    'city': 'الإسكندرية',
    'country': 'مصر',
    'calculation_method': 5,
    'use_gps': false,
  };

  Map<String, dynamic>? lastPutBody;

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async {
    return {'status': true, 'data': serverSettings};
  }

  @override
  Future<dynamic> put(String path, {dynamic body, Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async {
    if (body is Map<String, dynamic>) {
      lastPutBody = body;
      serverSettings = {...serverSettings, ...body};
    }
    return {'status': true, 'data': serverSettings};
  }

  @override
  Future<dynamic> post(String path, {dynamic body, Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async => {'status': true};

  @override
  Future<dynamic> postMultipart(String path, {required dynamic formData, Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async => {'status': true};

  @override
  Future<dynamic> delete(String path, {dynamic body, Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async => {'status': true};

  @override
  bool get hasToken => true;

  @override
  void setToken(String token) {}

  @override
  void clearToken() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PrayerTimesService Preferences Persistence Tests', () {
    test('Default values for azan, pre-alert, and flip-to-silence are true while silent ring defaults to false', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerTimesService(prefs: prefs);

      expect(service.isAzanEnabled, isTrue);
      expect(service.isPreAlertEnabled, isTrue);
      expect(service.isRingOnSilentEnabled, isFalse);
      expect(service.isFlipToSilenceEnabled, isTrue);
    });

    test('saveAzanEnabled properly persists false and true to preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerTimesService(prefs: prefs);

      await service.saveAzanEnabled(false);
      expect(service.isAzanEnabled, isFalse);

      await service.saveAzanEnabled(true);
      expect(service.isAzanEnabled, isTrue);
    });

    test('savePreAlertEnabled properly persists false and true to preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerTimesService(prefs: prefs);

      await service.savePreAlertEnabled(false);
      expect(service.isPreAlertEnabled, isFalse);

      await service.savePreAlertEnabled(true);
      expect(service.isPreAlertEnabled, isTrue);
    });

    test('saveRingOnSilentEnabled and saveFlipToSilenceEnabled persist properly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerTimesService(prefs: prefs);

      await service.saveRingOnSilentEnabled(false);
      await service.saveFlipToSilenceEnabled(false);
      expect(service.isRingOnSilentEnabled, isFalse);
      expect(service.isFlipToSilenceEnabled, isFalse);

      await service.saveRingOnSilentEnabled(true);
      await service.saveFlipToSilenceEnabled(true);
      expect(service.isRingOnSilentEnabled, isTrue);
      expect(service.isFlipToSilenceEnabled, isTrue);
    });

    test('saveCustomAzan and saveCustomPreSound persist and clear properly', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerTimesService(prefs: prefs);

      await service.saveCustomAzan(path: '/tmp/my_azan.mp3', name: 'My Azan');
      await service.saveCustomPreSound(path: '/tmp/my_takbir.mp3', name: 'My Takbir');
      expect(service.customAzanPath, '/tmp/my_azan.mp3');
      expect(service.customAzanName, 'My Azan');
      expect(service.customPreSoundPath, '/tmp/my_takbir.mp3');
      expect(service.customPreSoundName, 'My Takbir');

      await service.saveCustomAzan(path: null, name: null);
      await service.saveCustomPreSound(path: '', name: '');
      expect(service.customAzanPath, isNull);
      expect(service.customAzanName, isNull);
      expect(service.customPreSoundPath, isNull);
      expect(service.customPreSoundName, isNull);
    });
  });

  group('AzanVoicesCatalog & PrayerSoundCacheService Tests', () {
    test('Catalog provides reliable offline raw fallbacks for all voices and pre-prayer sounds', () {
      expect(AzanVoicesCatalog.voices.length, greaterThanOrEqualTo(25));
      expect(AzanVoicesCatalog.voices.first.id, 'naqshbandi');
      expect(AzanVoicesCatalog.voices.first.category, 'egypt');
      for (final voice in AzanVoicesCatalog.voices) {
        expect(voice.rawName, anyOf('azan', 'azan_12', 'azan_naqshbandi'));
        expect(voice.assetPath, isNotEmpty);
        expect(voice.category, isNotEmpty);
      }

      expect(AzanVoicesCatalog.findVoiceById('makkah').hasDedicatedFajr, isTrue);
      expect(AzanVoicesCatalog.findVoiceById('toubar').hasDedicatedFajr, isTrue);
      expect(AzanVoicesCatalog.findVoiceById('naqshbandi').name, contains('النقشبندي'));
      expect(AzanVoicesCatalog.findVoiceById('dosari').name, contains('الدوسري'));
      expect(AzanVoicesCatalog.findVoiceById('aqsa').name, contains('الأقصى'));

      expect(AzanVoicesCatalog.findPreSoundById('takbeer_gentle').rawName, 'quran_bismillah');
      expect(AzanVoicesCatalog.findPreSoundById('athan_makkah_short').rawName, 'azan');
      expect(AzanVoicesCatalog.findPreSoundById('wudu_water').rawName, 'tone_serene');
      expect(AzanVoicesCatalog.findPreSoundById('system_default').rawName, 'system');
    });

    test('resolvePreSound returns system mode when system_default is selected', () async {
      SharedPreferences.setMockInitialValues({'PREF_PRE_SOUND': 'system_default'});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerTimesService(prefs: prefs);

      final res = await PrayerSoundCacheService.instance.resolvePreSound(
        service,
        downloadIfMissing: false,
      );

      expect(res.soundMode, 'system');
      expect(res.fallbackRawName, 'system');
    });

    test('resolveAzanSound uses valid custom local file when present and falls back if missing', () async {
      final tempDir = await Directory.systemTemp.createTemp('wird_azan_test_');
      try {
        final customFile = File('${tempDir.path}/custom_azan.mp3');
        await customFile.writeAsBytes(List<int>.filled(2048, 7));

        SharedPreferences.setMockInitialValues({
          'PREF_CUSTOM_AZAN_PATH': customFile.path,
          'PREF_CUSTOM_AZAN_NAME': 'Custom Azan',
        });
        final prefs = await SharedPreferences.getInstance();
        final service = PrayerTimesService(prefs: prefs);

        final res = await PrayerSoundCacheService.instance.resolveAzanSound(
          service,
          downloadIfMissing: false,
        );
        expect(res.filePath, customFile.path);
        expect(res.fallbackRawName, 'azan');
        expect(res.soundMode, 'audio');

        await customFile.delete();
        final fallbackRes = await PrayerSoundCacheService.instance.resolveAzanSound(
          service,
          downloadIfMissing: false,
        );
        expect(fallbackRes.filePath, isEmpty);
        expect(fallbackRes.fallbackRawName, 'azan_naqshbandi');
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });

    test('Backend sync pushes and restores per-user Adhan & prayer settings', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeApi = _FakeApiConsumer();
      final service = PrayerTimesService(prefs: prefs, apiConsumer: fakeApi);

      // Fetch from backend
      final fetched = await service.fetchSettingsFromBackend();
      expect(fetched, isTrue);
      expect(service.savedAzanVoice, 'refaat');
      expect(service.savedPreSound, 'wudu_water');
      expect(service.isAzanEnabled, isFalse);
      expect(service.savedCity, 'الإسكندرية');

      // Update locally and push to backend
      await service.saveAzanVoice('alafasy');
      await service.savePreSound('takbeer_gentle');
      await service.saveRingOnSilentEnabled(true);
      await service.saveFlipToSilenceEnabled(true);
      await service.syncSettingsToBackend();

      expect(fakeApi.lastPutBody?['azan_voice'], 'alafasy');
      expect(fakeApi.lastPutBody?['pre_prayer_sound'], 'takbeer_gentle');
      expect(fakeApi.lastPutBody?['ring_on_silent'], isTrue);
      expect(fakeApi.lastPutBody?['flip_to_silence'], isTrue);
    });
  });
}
