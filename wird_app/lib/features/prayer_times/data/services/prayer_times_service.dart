import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/prayer_times_model.dart';

class PrayerTimesService {
  final Dio _dio;
  final SharedPreferences _prefs;

  PrayerTimesService({
    Dio? dio,
    required SharedPreferences prefs,
  })  : _dio = dio ?? Dio(),
        _prefs = prefs;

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

  String get savedCity => _prefs.getString(_prefCityKey) ?? 'العاشر من رمضان';
  String get savedCountry => _prefs.getString(_prefCountryKey) ?? 'مصر';
  int get savedMethod => _prefs.getInt(_prefMethodKey) ?? 5; // Default: Egyptian General Authority
  double? get savedLat => _prefs.getDouble(_prefLatKey) ?? 30.2994;
  double? get savedLng => _prefs.getDouble(_prefLngKey) ?? 31.7431;
  bool get useGps => _prefs.getBool(_prefUseGpsKey) ?? false;
  String get savedAzanVoice => _prefs.getString(_prefAzanVoiceKey) ?? 'makkah';
  String get savedFullAddress =>
      _prefs.getString(_prefFullAddressKey) ?? 'جمهورية مصر العربية • الشرقية • العاشر من رمضان';
  String get savedPreSound => _prefs.getString(_prefPreSoundKey) ?? 'takbeer_gentle';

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
}
