import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GeneralDhikrConfig {
  final bool enabled;
  final int intervalMinutes;
  final String phraseMode; // auto, subhanallah, istighfar, salawat, tahlil, hawqala
  final String quietStart; // HH:mm
  final String quietEnd; // HH:mm
  final String soundId; // soft_chime, silent, custom
  final String? customSoundPath;
  final String? customSoundName;

  const GeneralDhikrConfig({
    this.enabled = false,
    this.intervalMinutes = 60,
    this.phraseMode = 'auto',
    this.quietStart = '23:00',
    this.quietEnd = '05:00',
    this.soundId = 'soft_chime',
    this.customSoundPath,
    this.customSoundName,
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
      quietStart: prefs.getString(_kQuietStart) ?? '23:00',
      quietEnd: prefs.getString(_kQuietEnd) ?? '05:00',
      soundId: prefs.getString(_kSoundId) ?? 'soft_chime',
      customSoundPath: prefs.getString(_kCustomPath),
      customSoundName: prefs.getString(_kCustomName),
    );
  }

  Future<void> save(GeneralDhikrConfig config, {Dio? dio}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, config.enabled);
    await prefs.setInt(_kInterval, config.intervalMinutes);
    await prefs.setString(_kPhrase, config.phraseMode);
    await prefs.setString(_kQuietStart, config.quietStart);
    await prefs.setString(_kQuietEnd, config.quietEnd);
    await prefs.setString(_kSoundId, config.soundId);

    if (config.customSoundPath != null && config.customSoundPath!.isNotEmpty) {
      await prefs.setString(_kCustomPath, config.customSoundPath!);
      await prefs.setString(_kCustomName, config.customSoundName ?? 'صوت مخصص');
    } else {
      await prefs.remove(_kCustomPath);
      await prefs.remove(_kCustomName);
    }

    if (dio != null) {
      try {
        await dio.put('/prayer/settings', data: {
          'general_dhikr_enabled': config.enabled,
          'general_dhikr_interval_minutes': config.intervalMinutes,
          'general_dhikr_phrase_mode': config.phraseMode,
          'general_dhikr_quiet_start': config.quietStart,
          'general_dhikr_quiet_end': config.quietEnd,
          'general_dhikr_sound_id': config.soundId,
          'general_dhikr_custom_sound_name': config.customSoundName,
        });
      } catch (_) {}
    }
  }
}
