import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../network/api_consumer.dart';
import '../network/dio_consumer.dart';

class HadithTreasuresConfig {
  final bool dailyEnabled;
  final bool sunriseSunsetEnabled;
  final String dailyTime; // HH:mm
  final List<String> selectedIds;

  const HadithTreasuresConfig({
    this.dailyEnabled = true,
    this.sunriseSunsetEnabled = true,
    this.dailyTime = '15:30',
    this.selectedIds = const [],
  });

  HadithTreasuresConfig copyWith({
    bool? dailyEnabled,
    bool? sunriseSunsetEnabled,
    String? dailyTime,
    List<String>? selectedIds,
  }) {
    return HadithTreasuresConfig(
      dailyEnabled: dailyEnabled ?? this.dailyEnabled,
      sunriseSunsetEnabled: sunriseSunsetEnabled ?? this.sunriseSunsetEnabled,
      dailyTime: dailyTime ?? this.dailyTime,
      selectedIds: selectedIds ?? this.selectedIds,
    );
  }
}

class HadithTreasuresService {
  HadithTreasuresService._();
  static final HadithTreasuresService instance = HadithTreasuresService._();

  static const String _kDailyEnabled = 'hadith_treasures_daily_enabled';
  static const String _kSunriseSunsetEnabled = 'hadith_treasures_sunrise_sunset_enabled';
  static const String _kDailyTime = 'hadith_treasures_daily_time';
  static const String _kSelectedIds = 'hadith_treasures_selected_ids_json';

  Future<HadithTreasuresConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> ids = [];
    final rawIds = prefs.getString(_kSelectedIds);
    if (rawIds != null && rawIds.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawIds);
        if (decoded is List) {
          ids = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }

    return HadithTreasuresConfig(
      dailyEnabled: prefs.getBool(_kDailyEnabled) ?? true,
      sunriseSunsetEnabled: prefs.getBool(_kSunriseSunsetEnabled) ?? true,
      dailyTime: prefs.getString(_kDailyTime) ?? '15:30',
      selectedIds: ids,
    );
  }

  Future<void> applyFromBackendMap(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (data['hadith_treasures_daily_enabled'] is bool) {
      await prefs.setBool(_kDailyEnabled, data['hadith_treasures_daily_enabled'] as bool);
    }
    if (data['hadith_treasures_sunrise_sunset_enabled'] is bool) {
      await prefs.setBool(
        _kSunriseSunsetEnabled,
        data['hadith_treasures_sunrise_sunset_enabled'] as bool,
      );
    }
    final dailyTime = data['hadith_treasures_daily_time']?.toString();
    if (dailyTime != null && dailyTime.isNotEmpty) {
      await prefs.setString(_kDailyTime, dailyTime);
    }
    if (data['hadith_treasures_selected_ids'] is List) {
      final list = (data['hadith_treasures_selected_ids'] as List)
          .map((e) => e.toString())
          .toList();
      await prefs.setString(_kSelectedIds, jsonEncode(list));
    }
  }

  Future<void> save(HadithTreasuresConfig config, {ApiConsumer? apiConsumer}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDailyEnabled, config.dailyEnabled);
    await prefs.setBool(_kSunriseSunsetEnabled, config.sunriseSunsetEnabled);
    await prefs.setString(_kDailyTime, config.dailyTime);
    await prefs.setString(_kSelectedIds, jsonEncode(config.selectedIds));

    if (apiConsumer != null) {
      final hasAuth = apiConsumer is! DioConsumer ||
          (apiConsumer.client.options.headers['Authorization']?.toString().isNotEmpty ?? false);
      if (hasAuth) {
        try {
          await apiConsumer.put(
            ApiEndpoints.prayerSettings,
            body: {
              'hadith_treasures_daily_enabled': config.dailyEnabled,
              'hadith_treasures_sunrise_sunset_enabled': config.sunriseSunsetEnabled,
              'hadith_treasures_daily_time': config.dailyTime,
              'hadith_treasures_selected_ids': config.selectedIds,
            },
          );
        } catch (_) {}
      }
    }
  }
}
