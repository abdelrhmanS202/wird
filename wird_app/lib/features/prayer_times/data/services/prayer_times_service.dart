import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/general_dhikr_service.dart';
import '../../../../core/services/hadith_treasures_service.dart';
import '../../../../core/services/sunnah_reminders_service.dart';
import '../../../quran/data/services/mushaf_bookmark_service.dart';
import '../models/prayer_times_model.dart';
import 'prayer_sound_cache_service.dart';

class PrayerTimesService {
  final Dio _dio;
  final SharedPreferences _prefs;
  final ApiConsumer? _apiConsumer;

  PrayerTimesService({
    Dio? dio,
    required SharedPreferences prefs,
    ApiConsumer? apiConsumer,
  })  : _dio = dio ?? Dio(),
        _prefs = prefs,
        _apiConsumer = apiConsumer;

  static const String _cachedTimesKey = 'CACHED_PRAYER_TIMES';
  static const String _cachedDateKey = 'CACHED_PRAYER_DATE';
  static const String _prefCityKey = 'PREF_PRAYER_CITY';
  static const String _prefCountryKey = 'PREF_PRAYER_COUNTRY';
  static const String _prefMethodKey = 'PREF_PRAYER_METHOD';
  static const String _prefLatKey = 'PREF_PRAYER_LAT';
  static const String _prefLngKey = 'PREF_PRAYER_LNG';
  static const String _prefUseGpsKey = 'PREF_USE_GPS';
  static const String _prefAzanVoiceKey = 'PREF_AZAN_VOICE';
  static const String _prefFullAddressKey = 'PREF_FULL_ADDRESS';
  static const String _prefPreSoundKey = 'PREF_PRE_SOUND';
  static const String _prefAzanEnabledKey = 'PREF_AZAN_ENABLED';
  static const String _prefAzanPrayerPrefix = 'PREF_AZAN_ENABLED_';
  static const String _prefMushafBookmarkPageKey = 'PREF_MUSHAF_BOOKMARK_PAGE';
  static const List<String> prayerKeys = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  static const String _prefPreAlertEnabledKey = 'PREF_PRE_ALERT_ENABLED';
  static const String _prefCustomAzanPathKey = 'PREF_CUSTOM_AZAN_PATH';
  static const String _prefCustomAzanNameKey = 'PREF_CUSTOM_AZAN_NAME';
  static const String _prefCustomPreSoundPathKey = 'PREF_CUSTOM_PRE_SOUND_PATH';
  static const String _prefCustomPreSoundNameKey = 'PREF_CUSTOM_PRE_SOUND_NAME';
  static const String _prefRingOnSilentKey = 'PREF_ADHAN_RING_ON_SILENT';
  static const String _prefFlipToSilenceKey = 'PREF_ADHAN_FLIP_TO_SILENCE';
  static const String _prefFajrSpecialAzanKey = 'PREF_FAJR_SPECIAL_AZAN';
  static const String _prefFajrAzanVoiceKey = 'PREF_FAJR_AZAN_VOICE';
  static const String _prefFajrPreSoundKey = 'PREF_FAJR_PRE_SOUND';
  static const String _prefCustomFajrAzanPathKey = 'PREF_CUSTOM_FAJR_AZAN_PATH';
  static const String _prefCustomFajrAzanNameKey = 'PREF_CUSTOM_FAJR_AZAN_NAME';
  static const String _prefCustomFajrPrePathKey = 'PREF_CUSTOM_FAJR_PRE_PATH';
  static const String _prefCustomFajrPreNameKey = 'PREF_CUSTOM_FAJR_PRE_NAME';

  String get savedCity => _prefs.getString(_prefCityKey) ?? 'العاشر من رمضان';
  String get savedCountry => _prefs.getString(_prefCountryKey) ?? 'مصر';
  int get savedMethod => _prefs.getInt(_prefMethodKey) ?? 5; // Default: Egyptian General Authority
  double? get savedLat => _prefs.getDouble(_prefLatKey) ?? 30.2994;
  double? get savedLng => _prefs.getDouble(_prefLngKey) ?? 31.7431;
  bool get useGps => _prefs.getBool(_prefUseGpsKey) ?? false;
  String get savedAzanVoice => _prefs.getString(_prefAzanVoiceKey) ?? 'naqshbandi';
  String get savedFullAddress =>
      _prefs.getString(_prefFullAddressKey) ?? 'جمهورية مصر العربية • الشرقية • العاشر من رمضان';
  String get savedPreSound => _prefs.getString(_prefPreSoundKey) ?? 'takbeer_gentle';
  bool get isAzanEnabled => _prefs.getBool(_prefAzanEnabledKey) ?? true;
  int? get mushafBookmarkPage => _prefs.getInt(_prefMushafBookmarkPageKey);
  bool isAzanEnabledForPrayer(String prayerKey) =>
      _prefs.getBool('$_prefAzanPrayerPrefix${prayerKey.toLowerCase()}') ?? true;
  Map<String, bool> get enabledAzanPrayers => {
        for (final key in prayerKeys) key: isAzanEnabledForPrayer(key),
      };
  bool get isPreAlertEnabled => _prefs.getBool(_prefPreAlertEnabledKey) ?? true;
  int get preAlertMinutes => (_prefs.getInt('pre_alert_minutes') ?? 15).clamp(1, 60);

  Future<void> savePreAlertMinutes(int minutes) async {
    await _prefs.setInt('pre_alert_minutes', minutes.clamp(1, 60));
  }
  String? get customAzanPath => _prefs.getString(_prefCustomAzanPathKey);
  String? get customAzanName => _prefs.getString(_prefCustomAzanNameKey);
  String? get customPreSoundPath => _prefs.getString(_prefCustomPreSoundPathKey);
  String? get customPreSoundName => _prefs.getString(_prefCustomPreSoundNameKey);
  bool get isRingOnSilentEnabled => _prefs.getBool(_prefRingOnSilentKey) ?? false;
  bool get isFlipToSilenceEnabled => _prefs.getBool(_prefFlipToSilenceKey) ?? true;
  bool get isFajrSpecialAzanEnabled => _prefs.getBool(_prefFajrSpecialAzanKey) ?? true;
  String get savedFajrAzanVoice => _prefs.getString(_prefFajrAzanVoiceKey) ?? savedAzanVoice;
  String get savedFajrPreSound => _prefs.getString(_prefFajrPreSoundKey) ?? 'fajr_dedicated';
  String? get customFajrAzanPath => _prefs.getString(_prefCustomFajrAzanPathKey);
  String? get customFajrAzanName => _prefs.getString(_prefCustomFajrAzanNameKey);
  String? get customFajrPreSoundPath => _prefs.getString(_prefCustomFajrPrePathKey);
  String? get customFajrPreSoundName => _prefs.getString(_prefCustomFajrPreNameKey);

  Future<void> saveAzanEnabled(bool enabled) async {
    await _prefs.setBool(_prefAzanEnabledKey, enabled);
  }

  Future<void> saveMushafBookmarkPage(int? page) async {
    if (page == null || page < 1 || page > 604) {
      await _prefs.remove(_prefMushafBookmarkPageKey);
    } else {
      await _prefs.setInt(_prefMushafBookmarkPageKey, page);
    }
  }

  Future<void> saveAzanEnabledForPrayer(String prayerKey, bool enabled) async {
    await _prefs.setBool('$_prefAzanPrayerPrefix${prayerKey.toLowerCase()}', enabled);
  }

  Future<void> savePreAlertEnabled(bool enabled) async {
    await _prefs.setBool(_prefPreAlertEnabledKey, enabled);
  }

  Future<void> saveCustomAzan({String? path, String? name}) async {
    if (path == null || path.isEmpty) {
      await _prefs.remove(_prefCustomAzanPathKey);
      await _prefs.remove(_prefCustomAzanNameKey);
    } else {
      await _prefs.setString(_prefCustomAzanPathKey, path);
      await _prefs.setString(_prefCustomAzanNameKey, name ?? 'صوت أذان مخصص');
    }
  }

  Future<void> saveCustomPreSound({String? path, String? name}) async {
    if (path == null || path.isEmpty) {
      await _prefs.remove(_prefCustomPreSoundPathKey);
      await _prefs.remove(_prefCustomPreSoundNameKey);
    } else {
      await _prefs.setString(_prefCustomPreSoundPathKey, path);
      await _prefs.setString(_prefCustomPreSoundNameKey, name ?? 'صوت تنبيه مخصص');
    }
  }

  Future<void> saveRingOnSilentEnabled(bool enabled) async {
    await _prefs.setBool(_prefRingOnSilentKey, enabled);
  }

  Future<void> saveFlipToSilenceEnabled(bool enabled) async {
    await _prefs.setBool(_prefFlipToSilenceKey, enabled);
  }

  Future<void> saveFajrSpecialAzanEnabled(bool enabled) async {
    await _prefs.setBool(_prefFajrSpecialAzanKey, enabled);
  }

  Future<void> saveFajrAzanVoice(String voiceKey) async {
    await _prefs.setString(_prefFajrAzanVoiceKey, voiceKey);
  }

  Future<void> saveFajrPreSound(String soundKey) async {
    await _prefs.setString(_prefFajrPreSoundKey, soundKey);
  }

  Future<void> saveCustomFajrAzan({String? path, String? name}) async {
    if (path == null || path.isEmpty) {
      await _prefs.remove(_prefCustomFajrAzanPathKey);
      await _prefs.remove(_prefCustomFajrAzanNameKey);
    } else {
      await _prefs.setString(_prefCustomFajrAzanPathKey, path);
      await _prefs.setString(_prefCustomFajrAzanNameKey, name ?? 'أذان فجر مخصص');
    }
  }

  Future<void> saveCustomFajrPreSound({String? path, String? name}) async {
    if (path == null || path.isEmpty) {
      await _prefs.remove(_prefCustomFajrPrePathKey);
      await _prefs.remove(_prefCustomFajrPreNameKey);
    } else {
      await _prefs.setString(_prefCustomFajrPrePathKey, path);
      await _prefs.setString(_prefCustomFajrPreNameKey, name ?? 'تنبيه فجر مخصص');
    }
  }

  Future<void> saveLocationPreferences({
    required String city,
    required String country,
    int? method,
    double? latitude,
    double? longitude,
    bool? useGps,
    String? fullAddress,
  }) async {
    await _prefs.setString(_prefCityKey, city);
    await _prefs.setString(_prefCountryKey, country);
    if (method != null) await _prefs.setInt(_prefMethodKey, method);
    if (latitude != null) await _prefs.setDouble(_prefLatKey, latitude);
    if (longitude != null) await _prefs.setDouble(_prefLngKey, longitude);
    if (useGps != null) await _prefs.setBool(_prefUseGpsKey, useGps);
    if (fullAddress != null) await _prefs.setString(_prefFullAddressKey, fullAddress);
  }

  Future<void> saveAzanVoice(String voiceKey) async {
    await _prefs.setString(_prefAzanVoiceKey, voiceKey);
  }

  Future<void> savePreSound(String soundKey) async {
    await _prefs.setString(_prefPreSoundKey, soundKey);
  }

  /// Fetches prayer times from API with automatic GPS, location fallback, and local caching
  Future<PrayerTimesModel> getTodayTimings({bool forceRefresh = false}) async {
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    // 1. Check local cache first if not forced refresh and cache matches today
    final cachedDate = _prefs.getString(_cachedDateKey);
    final cachedData = _prefs.getString(_cachedTimesKey);
    if (!forceRefresh && cachedDate == todayStr && cachedData != null) {
      try {
        final json = jsonDecode(cachedData) as Map<String, dynamic>;
        return PrayerTimesModel.fromJson(json);
      } catch (_) {}
    }

    // 2. Attempt fetching from Aladhan API
    try {
      Position? position;
      String currentCity = savedCity;
      String currentCountry = savedCountry;

      if (useGps) {
        try {
          final serviceEnabled = await Geolocator.isLocationServiceEnabled();
          if (serviceEnabled) {
            var permission = await Geolocator.checkPermission();
            if (permission == LocationPermission.denied) {
              permission = await Geolocator.requestPermission();
            }
            if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
              position = await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.medium,
                  timeLimit: Duration(seconds: 4),
                ),
              );

              // Persist real GPS coordinates so QiblaCompassScreen and offline calculations stay accurate
              await _prefs.setDouble(_prefLatKey, position.latitude);
              await _prefs.setDouble(_prefLngKey, position.longitude);

              // Reverse geocoding for Arabic city name
              try {
                final geoRes = await _dio.get(
                  'https://nominatim.openstreetmap.org/reverse',
                  queryParameters: {
                    'format': 'json',
                    'lat': position.latitude,
                    'lon': position.longitude,
                    'accept-language': 'ar',
                  },
                  options: Options(
                    receiveTimeout: const Duration(seconds: 3),
                    headers: {'User-Agent': 'WirdApp/1.0 (contact@wird.app)'},
                  ),
                );
                if (geoRes.statusCode == 200 && geoRes.data != null) {
                  final addr = geoRes.data['address'] as Map<String, dynamic>?;
                  if (addr != null) {
                    final town = addr['city'] ?? addr['town'] ?? addr['village'] ?? addr['suburb'] ?? addr['state'];
                    final state = addr['state'] ?? addr['state_district'] ?? '';
                    final country = addr['country'] ?? 'مصر';
                    if (town != null && town.toString().trim().isNotEmpty) {
                      currentCity = town.toString();
                      await _prefs.setString(_prefCityKey, currentCity);
                      final full = '$country • $state • $currentCity (${position.latitude.toStringAsFixed(3)}° N, ${position.longitude.toStringAsFixed(3)}° E)';
                      await _prefs.setString(_prefFullAddressKey, full);
                    }
                  }
                }
              } catch (_) {}
            }
          }
        } catch (_) {
          // Fallback silently if GPS fails
        }
      }

      Response response;
      final timestamp = (now.millisecondsSinceEpoch / 1000).round();

      final lat = position?.latitude ?? savedLat;
      final lng = position?.longitude ?? savedLng;

      if (lat != null && lng != null) {
        response = await _dio.get(
          'https://api.aladhan.com/v1/timings/$timestamp',
          queryParameters: {
            'latitude': lat,
            'longitude': lng,
            'method': savedMethod,
          },
          options: Options(receiveTimeout: const Duration(seconds: 8)),
        );
      } else {
        response = await _dio.get(
          'https://api.aladhan.com/v1/timingsByCity',
          queryParameters: {
            'city': currentCity,
            'country': currentCountry,
            'method': savedMethod,
          },
          options: Options(receiveTimeout: const Duration(seconds: 8)),
        );
      }

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>;
        final model = PrayerTimesModel.fromAladhanJson(
          data,
          city: currentCity,
          country: currentCountry,
        );

        // Cache the result locally for offline reliability
        await _prefs.setString(_cachedTimesKey, jsonEncode(model.toJson()));
        await _prefs.setString(_cachedDateKey, todayStr);

        return model;
      }
    } catch (_) {
      // 3. Fallback to cache if network request fails
      if (cachedData != null) {
        try {
          final json = jsonDecode(cachedData) as Map<String, dynamic>;
          return PrayerTimesModel.fromJson(json);
        } catch (_) {}
      }
    }

    // 4. Default Egyptian fallback calculation
    return PrayerTimesModel.defaultCairo();
  }

  bool get _hasAuthToken => _apiConsumer?.hasToken ?? false;

  /// Fetches per-user prayer & Adhan preferences from the Laravel backend.
  Future<bool> fetchSettingsFromBackend() async {
    if (_apiConsumer == null || !_hasAuthToken) return false;
    try {
      final response = await _apiConsumer
          .get(ApiEndpoints.prayerSettings)
          .timeout(const Duration(seconds: 5));
      if (response is! Map<String, dynamic>) return false;
      final data = response['data'];
      if (data is! Map<String, dynamic>) return false;

      final azanVoice = data['azan_voice']?.toString();
      final preSound = data['pre_prayer_sound']?.toString();

      if (azanVoice == 'custom') {
        final customUrl = data['custom_azan_url']?.toString();
        final customName = data['custom_azan_name']?.toString();
        final localPath = customAzanPath;
        final hasLocal = localPath != null &&
            localPath.isNotEmpty &&
            await File(localPath).exists();
        if (!hasLocal && customUrl != null && customUrl.isNotEmpty) {
          final downloaded = await PrayerSoundCacheService.instance
              .cacheRemoteCustomAudio(customUrl, 'azan');
          if (downloaded != null) {
            await saveCustomAzan(path: downloaded, name: customName);
          }
        }
      } else if (azanVoice != null && azanVoice.isNotEmpty) {
        await saveAzanVoice(azanVoice);
        await saveCustomAzan(path: null, name: null);
      }

      if (preSound == 'custom') {
        final customUrl = data['custom_pre_sound_url']?.toString();
        final customName = data['custom_pre_sound_name']?.toString();
        final localPath = customPreSoundPath;
        final hasLocal = localPath != null &&
            localPath.isNotEmpty &&
            await File(localPath).exists();
        if (!hasLocal && customUrl != null && customUrl.isNotEmpty) {
          final downloaded = await PrayerSoundCacheService.instance
              .cacheRemoteCustomAudio(customUrl, 'pre');
          if (downloaded != null) {
            await saveCustomPreSound(path: downloaded, name: customName);
          }
        }
      } else if (preSound != null && preSound.isNotEmpty) {
        await savePreSound(preSound);
        await saveCustomPreSound(path: null, name: null);
      }

      if (data['azan_enabled'] is bool) {
        await saveAzanEnabled(data['azan_enabled'] as bool);
      }
      if (data['azan_enabled_prayers'] is Map) {
        final map = Map<String, dynamic>.from(data['azan_enabled_prayers'] as Map);
        for (final key in prayerKeys) {
          if (map[key] is bool) {
            await saveAzanEnabledForPrayer(key, map[key] as bool);
          }
        }
      }
      if (data['mushaf_bookmark_page'] is num) {
        await saveMushafBookmarkPage((data['mushaf_bookmark_page'] as num).toInt());
      } else if (data.containsKey('mushaf_bookmark_page') && data['mushaf_bookmark_page'] == null) {
        await saveMushafBookmarkPage(null);
      }
      if (data['mushaf_bookmarks'] is List) {
        final remoteUserId = (data['user_id'] as num?)?.toInt() ?? MushafBookmarkService.instance.activeUserId;
        if (remoteUserId > 0) {
          await MushafBookmarkService.instance.applyFromBackendList(
            data['mushaf_bookmarks'] as List,
            userId: remoteUserId,
          );
        }
      }
      if (data['pre_alert_minutes'] is num) {
        await savePreAlertMinutes((data['pre_alert_minutes'] as num).toInt());
      }
      await GeneralDhikrService.instance.applyFromBackendMap(data);
      await SunnahRemindersService.instance.applyFromBackendMap(data);
      await HadithTreasuresService.instance.applyFromBackendMap(data);
      if (data['pre_alert_enabled'] is bool) {
        await savePreAlertEnabled(data['pre_alert_enabled'] as bool);
      }
      if (data['ring_on_silent'] is bool) {
        await saveRingOnSilentEnabled(data['ring_on_silent'] as bool);
      }
      if (data['flip_to_silence'] is bool) {
        await saveFlipToSilenceEnabled(data['flip_to_silence'] as bool);
      }
      if (data['use_fajr_special_azan'] is bool) {
        await saveFajrSpecialAzanEnabled(data['use_fajr_special_azan'] as bool);
      }
      final fajrAzanVoice = data['fajr_azan_voice']?.toString();
      if (fajrAzanVoice != null && fajrAzanVoice.isNotEmpty) {
        await saveFajrAzanVoice(fajrAzanVoice);
      }
      final fajrPreSound = data['fajr_pre_prayer_sound']?.toString();
      if (fajrPreSound != null && fajrPreSound.isNotEmpty) {
        await saveFajrPreSound(fajrPreSound);
      }

      final city = data['city']?.toString();
      final country = data['country']?.toString();
      if (city != null && city.isNotEmpty && country != null && country.isNotEmpty) {
        await saveLocationPreferences(
          city: city,
          country: country,
          method: (data['calculation_method'] as num?)?.toInt(),
          latitude: (data['latitude'] as num?)?.toDouble(),
          longitude: (data['longitude'] as num?)?.toDouble(),
          useGps: data['use_gps'] as bool?,
          fullAddress: data['full_address']?.toString(),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pushes the current user's prayer & Adhan preferences to the Laravel backend.
  Future<void> syncSettingsToBackend() async {
    if (_apiConsumer == null || !_hasAuthToken) return;
    try {
      final hasCustomAzan = customAzanPath != null && customAzanPath!.isNotEmpty;
      final hasCustomPre = customPreSoundPath != null && customPreSoundPath!.isNotEmpty;

      await _apiConsumer.put(
        ApiEndpoints.prayerSettings,
        body: {
          'azan_voice': hasCustomAzan ? 'custom' : savedAzanVoice,
          'pre_prayer_sound': hasCustomPre ? 'custom' : savedPreSound,
          'custom_azan_name': hasCustomAzan ? customAzanName : null,
          'custom_pre_sound_name': hasCustomPre ? customPreSoundName : null,
          'azan_enabled': isAzanEnabled,
          'azan_enabled_prayers': enabledAzanPrayers,
          'mushaf_bookmark_page': mushafBookmarkPage,
          if (!MushafBookmarkService.instance.isGuest && MushafBookmarkService.instance.isLoaded)
            'mushaf_bookmarks': MushafBookmarkService.instance.exportAsJsonList(),
          'pre_alert_enabled': isPreAlertEnabled,
          'pre_alert_minutes': preAlertMinutes,
          'ring_on_silent': isRingOnSilentEnabled,
          'flip_to_silence': isFlipToSilenceEnabled,
          'use_fajr_special_azan': isFajrSpecialAzanEnabled,
          'fajr_azan_voice': savedFajrAzanVoice,
          'fajr_pre_prayer_sound': savedFajrPreSound,
          'city': savedCity,
          'country': savedCountry,
          'calculation_method': savedMethod,
          'latitude': savedLat,
          'longitude': savedLng,
          'use_gps': useGps,
          'full_address': savedFullAddress,
        },
      );
    } catch (_) {}
  }

  /// Uploads a custom audio file (Adhan or pre-prayer Takbira) to the user's backend storage.
  Future<void> uploadCustomAudioToBackend({
    required String slot,
    required String filePath,
    required String fileName,
  }) async {
    if (_apiConsumer == null || !_hasAuthToken) return;
    try {
      final file = File(filePath);
      if (!await file.exists()) return;
      final formData = FormData.fromMap({
        'slot': slot,
        'display_name': fileName,
        'audio': await MultipartFile.fromFile(filePath, filename: fileName),
      });
      await _apiConsumer.postMultipart(
        ApiEndpoints.prayerCustomAudio,
        formData: formData,
      );
    } catch (_) {}
  }
}
