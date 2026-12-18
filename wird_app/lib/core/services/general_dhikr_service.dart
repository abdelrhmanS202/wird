import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../network/api_consumer.dart';
import '../network/dio_consumer.dart';

class GeneralDhikrConfig {
  final bool enabled;
  final int intervalMinutes;
  final String phraseMode; // auto, subhanallah, istighfar, salawat, tahlil, hawqala
  final String quietStart; // HH:mm
  final String quietEnd; // HH:mm
  final String soundId; // soft_chime, silent, custom
  final String? customSoundPath;
  final String? customSoundName;
  final bool fridayEnabled;
  final bool fridayIncludeThursdayNight;
  final int fridayIntervalMinutes;
  final String fridaySoundId; // yaaimsale, dosari_salawat, minshawi_salawat, silent

  const GeneralDhikrConfig({
    this.enabled = false,
    this.intervalMinutes = 60,
    this.phraseMode = 'auto',
    this.quietStart = '22:00',
    this.quietEnd = '05:00',
    this.soundId = 'soft_chime',
    this.customSoundPath,
    this.customSoundName,
    this.fridayEnabled = true,
    this.fridayIncludeThursdayNight = true,
    this.fridayIntervalMinutes = 60,
    this.fridaySoundId = 'yaaimsale',
  });

  GeneralDhikrConfig copyWith({
    bool? enabled,
    int? intervalMinutes,
    String? phraseMode,
    String? quietStart,
    String? quietEnd,
    String? soundId,
    String? customSoundPath,
    String? customSoundName,
    bool clearCustomSound = false,
    bool? fridayEnabled,
    bool? fridayIncludeThursdayNight,
    int? fridayIntervalMinutes,
    String? fridaySoundId,
  }) {
    return GeneralDhikrConfig(
      enabled: enabled ?? this.enabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      phraseMode: phraseMode ?? this.phraseMode,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
      soundId: soundId ?? this.soundId,
      customSoundPath: clearCustomSound ? null : (customSoundPath ?? this.customSoundPath),
      customSoundName: clearCustomSound ? null : (customSoundName ?? this.customSoundName),
      fridayEnabled: fridayEnabled ?? this.fridayEnabled,
      fridayIncludeThursdayNight: fridayIncludeThursdayNight ?? this.fridayIncludeThursdayNight,
      fridayIntervalMinutes: fridayIntervalMinutes ?? this.fridayIntervalMinutes,
      fridaySoundId: fridaySoundId ?? this.fridaySoundId,
    );
  }
}

class GeneralDhikrService {
  GeneralDhikrService._();
  static final GeneralDhikrService instance = GeneralDhikrService._();

  static const String _kEnabled = 'general_dhikr_enabled';
  static const String _kInterval = 'general_dhikr_interval_minutes';
  static const String _kPhrase = 'general_dhikr_phrase_mode';
  static const String _kQuietStart = 'general_dhikr_quiet_start';
  static const String _kQuietEnd = 'general_dhikr_quiet_end';
  static const String _kSoundId = 'general_dhikr_sound_id';
  static const String _kCustomPath = 'general_dhikr_custom_path';
  static const String _kCustomName = 'general_dhikr_custom_name';
  static const String _kFridayEnabled = 'general_dhikr_friday_enabled';
  static const String _kFridayThursdayNight = 'general_dhikr_friday_thursday_night';
  static const String _kFridayInterval = 'general_dhikr_friday_interval';
  static const String _kFridaySoundId = 'general_dhikr_friday_sound_id';

  static const List<String> autoPhrases = [
    'سبحان الله وبحمده، سبحان الله العظيم 🌿',
    'أستغفر الله العظيم وأتوب إليه 🤍',
    'اللهم صلِّ وسلم على نبينا محمد ﷺ 🌸',
    'لا إله إلا الله وحده لا شريك له ✨',
    'لا حول ولا قوة إلا بالله العلي العظيم 💫',
    'الحمد لله حمداً كثيراً طيباً مباركاً فيه 🤲',
  ];

  static String phraseForMode(String mode, int index) {
    switch (mode) {
      case 'subhanallah':
        return 'سبحان الله وبحمده، سبحان الله العظيم 🌿';
      case 'istighfar':
        return 'أستغفر الله العظيم وأتوب إليه 🤍';
      case 'salawat':
        return 'اللهم صلِّ وسلم على نبينا محمد ﷺ 🌸';
      case 'tahlil':
        return 'لا إله إلا الله وحده لا شريك له ✨';
      case 'hawqala':
        return 'لا حول ولا قوة إلا بالله العلي العظيم 💫';
      default:
        return autoPhrases[index % autoPhrases.length];
    }
  }

  Future<GeneralDhikrConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return GeneralDhikrConfig(
      enabled: prefs.getBool(_kEnabled) ?? false,
      intervalMinutes: prefs.getInt(_kInterval) ?? 60,
      phraseMode: prefs.getString(_kPhrase) ?? 'auto',
      quietStart: prefs.getString(_kQuietStart) ?? '22:00',
      quietEnd: prefs.getString(_kQuietEnd) ?? '05:00',
      soundId: prefs.getString(_kSoundId) ?? 'soft_chime',
      customSoundPath: prefs.getString(_kCustomPath),
      customSoundName: prefs.getString(_kCustomName),
      fridayEnabled: prefs.getBool(_kFridayEnabled) ?? true,
      fridayIncludeThursdayNight: prefs.getBool(_kFridayThursdayNight) ?? true,
      fridayIntervalMinutes: prefs.getInt(_kFridayInterval) ?? 60,
      fridaySoundId: _normalizeFridaySoundId(prefs.getString(_kFridaySoundId)),
    );
  }

  Future<void> applyFromBackendMap(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (data['general_dhikr_enabled'] is bool) {
      await prefs.setBool(_kEnabled, data['general_dhikr_enabled'] as bool);
    }
    if (data['general_dhikr_interval_minutes'] is num) {
      await prefs.setInt(_kInterval, (data['general_dhikr_interval_minutes'] as num).toInt());
    }
    final phraseMode = data['general_dhikr_phrase_mode']?.toString();
    if (phraseMode != null && phraseMode.isNotEmpty) {
      await prefs.setString(_kPhrase, phraseMode);
    }
    final quietStart = data['general_dhikr_quiet_start']?.toString();
    if (quietStart != null && quietStart.isNotEmpty) {
      await prefs.setString(_kQuietStart, quietStart);
    }
    final quietEnd = data['general_dhikr_quiet_end']?.toString();
    if (quietEnd != null && quietEnd.isNotEmpty) {
      await prefs.setString(_kQuietEnd, quietEnd);
    }
    final soundId = data['general_dhikr_sound_id']?.toString();
    if (soundId != null && soundId.isNotEmpty) {
      await prefs.setString(_kSoundId, soundId);
    }
    if (data['general_dhikr_friday_enabled'] is bool) {
      await prefs.setBool(_kFridayEnabled, data['general_dhikr_friday_enabled'] as bool);
    }
    if (data['general_dhikr_friday_thursday_night'] is bool) {
      await prefs.setBool(_kFridayThursdayNight, data['general_dhikr_friday_thursday_night'] as bool);
    }
    if (data['general_dhikr_friday_interval_minutes'] is num) {
      await prefs.setInt(_kFridayInterval, (data['general_dhikr_friday_interval_minutes'] as num).toInt());
    }
    final fridaySoundId = data['general_dhikr_friday_sound_id']?.toString();
    if (fridaySoundId != null && fridaySoundId.isNotEmpty) {
      await prefs.setString(_kFridaySoundId, _normalizeFridaySoundId(fridaySoundId));
    }
  }

  static String _normalizeFridaySoundId(String? id) {
    if (id == null || id.isEmpty) return 'yaaimsale';
    if (id == 'alafasy_salawat') return 'dosari_salawat';
    return id;
  }

  Future<void> save(
    GeneralDhikrConfig config, {
    ApiConsumer? apiConsumer,
    Dio? dio,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, config.enabled);
    await prefs.setInt(_kInterval, config.intervalMinutes);
    await prefs.setString(_kPhrase, config.phraseMode);
    await prefs.setString(_kQuietStart, config.quietStart);
    await prefs.setString(_kQuietEnd, config.quietEnd);
    await prefs.setString(_kSoundId, config.soundId);
    await prefs.setBool(_kFridayEnabled, config.fridayEnabled);
    await prefs.setBool(_kFridayThursdayNight, config.fridayIncludeThursdayNight);
    await prefs.setInt(_kFridayInterval, config.fridayIntervalMinutes);
    await prefs.setString(_kFridaySoundId, config.fridaySoundId);

    if (config.customSoundPath != null && config.customSoundPath!.isNotEmpty) {
      await prefs.setString(_kCustomPath, config.customSoundPath!);
      await prefs.setString(_kCustomName, config.customSoundName ?? 'صوت مخصص');
    } else {
      await prefs.remove(_kCustomPath);
      await prefs.remove(_kCustomName);
    }

    final payload = {
      'general_dhikr_enabled': config.enabled,
      'general_dhikr_interval_minutes': config.intervalMinutes,
      'general_dhikr_phrase_mode': config.phraseMode,
      'general_dhikr_quiet_start': config.quietStart,
      'general_dhikr_quiet_end': config.quietEnd,
      'general_dhikr_sound_id': config.soundId,
      'general_dhikr_custom_sound_name': config.customSoundName,
      'general_dhikr_friday_enabled': config.fridayEnabled,
      'general_dhikr_friday_thursday_night': config.fridayIncludeThursdayNight,
      'general_dhikr_friday_interval_minutes': config.fridayIntervalMinutes,
      'general_dhikr_friday_sound_id': config.fridaySoundId,
    };

    if (apiConsumer != null) {
      final hasAuth = apiConsumer is! DioConsumer ||
          (apiConsumer.client.options.headers['Authorization']?.toString().isNotEmpty ?? false);
      if (hasAuth) {
        try {
          await apiConsumer.put(ApiEndpoints.prayerSettings, body: payload);
        } catch (_) {}
      }
    } else if (dio != null) {
      try {
        await dio.put(ApiEndpoints.prayerSettings, data: payload);
      } catch (_) {}
    }
  }
}
