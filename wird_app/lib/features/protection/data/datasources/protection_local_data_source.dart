import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/protection_stats_entity.dart';
import '../models/protection_settings_model.dart';
import '../models/blocked_app_model.dart';
import '../models/protection_stats_model.dart';

abstract class ProtectionLocalDataSource {
  Future<ProtectionSettingsModel> getSettings();
  Future<void> saveSettings(ProtectionSettingsModel settings);

  Future<List<BlockedAppModel>> getBlockedApps();
  Future<void> saveBlockedApps(List<BlockedAppModel> apps);

  Future<ProtectionStatsModel> getStats();
  Future<void> recordWebBlock();
  Future<void> recordAppBlock(String packageName);
  Future<void> recordSpiritualVictory();

  Future<List<String>> getBlockedKeywords();
  Future<void> saveBlockedKeywords(List<String> keywords);
}

class ProtectionLocalDataSourceImpl implements ProtectionLocalDataSource {
  final SharedPreferences sharedPreferences;

  static const String _keySettings = 'wird_protection_settings';
  static const String _keyBlockedApps = 'wird_protection_blocked_apps';
  static const String _keyStats = 'wird_protection_stats';
  static const String _keyKeywords = 'wird_protection_keywords';

  ProtectionLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<ProtectionSettingsModel> getSettings() async {
    final raw = sharedPreferences.getString(_keySettings);
    if (raw != null && raw.isNotEmpty) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(raw);
        return ProtectionSettingsModel.fromJson(decoded);
      } catch (_) {}
    }
    return const ProtectionSettingsModel(
      blockSocialDuringPrayer: true,
      prayerBlockDurationMinutes: 30,
      blockSocialDuringWird: true,
      socialReminderIntervalMinutes: 15,
      temptationApps: [],
      customWebsites: [],
      customKeywords: [],
    );
  }

  @override
  Future<void> saveSettings(ProtectionSettingsModel settings) async {
    await sharedPreferences.setString(_keySettings, jsonEncode(settings.toJson()));
    await sharedPreferences.setBool('wird_block_social_during_prayer', settings.blockSocialDuringPrayer);
    await sharedPreferences.setBool('wird_block_social_during_wird', settings.blockSocialDuringWird);
    await sharedPreferences.setInt('wird_social_reminder_interval_minutes', settings.socialReminderIntervalMinutes);
  }

  @override
  Future<List<BlockedAppModel>> getBlockedApps() async {
    final raw = sharedPreferences.getString(_keyBlockedApps);
    if (raw != null && raw.isNotEmpty) {
      try {
        final List<dynamic> list = jsonDecode(raw);
        return list.map((e) => BlockedAppModel.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }
    // Return default recommended block list (X, Reddit, Instagram, TikTok, Telegram)
    return _getDefaultSocialApps();
  }

  @override
  Future<void> saveBlockedApps(List<BlockedAppModel> apps) async {
    final list = apps.map((e) => e.toJson()).toList();
    await sharedPreferences.setString(_keyBlockedApps, jsonEncode(list));
  }

  @override
  Future<ProtectionStatsModel> getStats() async {
    final raw = sharedPreferences.getString(_keyStats);
    ProtectionStatsModel current = const ProtectionStatsModel();
    if (raw != null && raw.isNotEmpty) {
      try {
        final Map<String, dynamic> decoded = jsonDecode(raw);
        current = ProtectionStatsModel.fromJson(decoded);
      } catch (_) {}
    }
    final updated = _updateStreakIfNeeded(current);
    if (updated.streakDays != current.streakDays ||
        updated.lastActiveDate != current.lastActiveDate ||
        raw == null ||
        raw.isEmpty) {
      await _saveStats(updated);
    }
    return updated;
  }

  @override
  Future<void> recordWebBlock() async {
    final stats = await getStats();
    final today = _getTodayStr();
    final updatedDaily = Map<String, int>.from(stats.dailyWebBlocks);
    updatedDaily[today] = (updatedDaily[today] ?? 0) + 1;

    final updated = stats.copyWith(
      totalWebBlocks: stats.totalWebBlocks + 1,
      dailyWebBlocks: updatedDaily,
    );
    await _saveStats(updated);
  }

  @override
  Future<void> recordAppBlock(String packageName) async {
    final stats = await getStats();
    final today = _getTodayStr();
    final updatedDaily = Map<String, int>.from(stats.dailyAppBlocks);
    updatedDaily[today] = (updatedDaily[today] ?? 0) + 1;

    final updated = stats.copyWith(
      totalAppBlocks: stats.totalAppBlocks + 1,
      dailyAppBlocks: updatedDaily,
    );
    await _saveStats(updated);
  }

  @override
  Future<void> recordSpiritualVictory() async {
    final stats = await getStats();
    final today = _getTodayStr();
    final updatedDaily = Map<String, int>.from(stats.dailyVictories);
    updatedDaily[today] = (updatedDaily[today] ?? 0) + 1;

    final updated = stats.copyWith(
      completedReminders: stats.completedReminders + 1,
      dailyVictories: updatedDaily,
    );
    await _saveStats(updated);
  }

  @override
  Future<List<String>> getBlockedKeywords() async {
    final list = sharedPreferences.getStringList(_keyKeywords);
    final defaults = _getDefaultKeywords();
    if (list != null && list.isNotEmpty) {
      // Merge defaults with saved so new terms (+18, افلام اباحية) are seamlessly included
      final merged = {...list, ...defaults}.toList();
      return merged;
    }
    // Default initial keyword seed
    return defaults;
  }

  @override
  Future<void> saveBlockedKeywords(List<String> keywords) async {
    await sharedPreferences.setStringList(_keyKeywords, keywords);
  }

  // --- Private Helpers ---

  Future<void> _saveStats(ProtectionStatsEntity stats) async {
    final model = ProtectionStatsModel.fromEntity(stats);
    await sharedPreferences.setString(_keyStats, jsonEncode(model.toJson()));
  }

  String _getTodayStr() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  ProtectionStatsModel _updateStreakIfNeeded(ProtectionStatsModel current) {
    final today = _getTodayStr();
    if (current.lastActiveDate.isEmpty) {
      return ProtectionStatsModel.fromEntity(
        current.copyWith(streakDays: 1, lastActiveDate: today),
      );
    }

    if (current.lastActiveDate == today) {
      return current;
    }

    try {
      final lastDate = DateTime.parse(current.lastActiveDate);
      final nowDate = DateTime.parse(today);
      final diff = nowDate.difference(lastDate).inDays;

      if (diff == 1) {
        // Consecutive day
        return ProtectionStatsModel.fromEntity(
          current.copyWith(
            streakDays: current.streakDays + 1,
            lastActiveDate: today,
          ),
        );
      } else if (diff > 1) {
        // Streak broken
        return ProtectionStatsModel.fromEntity(
          current.copyWith(
            streakDays: 1,
            lastActiveDate: today,
          ),
        );
      }
    } catch (_) {}

    return current;
  }

  List<BlockedAppModel> _getDefaultSocialApps() {
    // Default to empty list so no apps are blocked automatically without the user explicitly choosing them
    return const [];
  }

  List<String> _getDefaultKeywords() {
    return [
      '+18',
      '18+',
      'افلام +18',
      'أفلام +18',
      'مقاطع +18',
      'فيديوهات +18',
      'صور +18',
      'محتوى +18',
      'سكس +18',
      'افلام اباحية',
      'أفلام إباحية',
      'فيلم اباحي',
      'فيلم إباحي',
      'افلام جنسية',
      'أفلام جنسية',
      'فيلم جنسي',
      'مواقع اباحية',
      'مواقع إباحية',
      'موقع اباحي',
      'مواقع جنسية',
      'صور عارية',
      'صور عري',
      'فيديو عاري',
      'مقاطع عارية',
      'فضيحة جنسية',
      'تسريب جنسي',
      'رقص ساخن',
      'رقص عاري',
      'رقص منازل ساخن',
      'رقص منزلي ساخن',
      'رقص بلدي ساخن',
      'رقص شرقي ساخن',
      'رقص فاجر',
      'رقص غرف نوم',
      'رقص ملط',
      'رقص خليجي خاص',
      'رقص اماراتي ساخن',
      'رقص شيلات ساخن',
      'رقص مغربي ساخن',
      'شطيح ساخن',
      'شطيح مغربي ساخن',
      'رقص لايف ساخن',
      'رقص بنات ساخن',
      'سهرات خاصة',
      'سهرة خاصة',
      'سهرات بنات',
      'جلسات خاصة',
      'سهرات خليجية',
      'مقاطع سهرات',
      'سوالف كبار',
      'سوالف ليل',
      'بثوث ساخنة',
      'بثوث تانجو',
      'تانجو لايف ساخن',
      'تانغو مسرب',
      'مقاطع تانجو',
      'لايفات ساخنة',
      'بث مباشر ساخن',
      'استعراض بنات',
      'استعراض خاص',
      'استعراض ملط',
      'استعراض لحم',
      'مقاطع مسربة',
      'تسريبات مسربة',
      'فضايح بنات',
      'فضايح خليجيات',
      'فضايح تيك توك',
      'فضايح لايف',
      'بنات سناب ساخن',
      'بنات ملط',
      'مقاطع ملط',
      'سكس عربي',
      'سكس مترجم',
      'سكس خليجي',
      'سكس مصري',
      'سكس مغربي',
      'سكس عراقي',
      'سكس تونسي',
      'سكس جزائري',
      'سكس سوري',
      'سكس لبناني',
      'سكس سعودي',
      'سكس اماراتي',
      'سكس كويتي',
      'افلام سكس',
      'أفلام سكس',
      'مقاطع سكس',
      'فيديوهات سكس',
      'سكس بنات',
      'عرب نار',
      'سكس شغال',
      'أنمي للكبار',
      'قصص جنسية',
      'شات جنسي',
      'تعارف جنسي',
      'كاميرات جنسية',
      'بث مباشر جنسي',
      'مثير',
      'مثيرة',
      'مثيره',
      'مقاطع مثيرة',
      'صور مثيرة',
      'مشاهد مثيرة',
      'فيديوهات مثيرة',
      'محتوى مثير',
      'رقص مثير',
      'لبس مثير',
      'نسوانجي ساخن',
      'نسوان بلدي',
      'حاجات عيب',
      'حاجه عيب',
      'مقاطع عيب',
      'فيديوهات عيب',
      'صور عيب',
      'كلام عيب',
      'حاجات عيب للكبار',
      'قليل الادب',
      'قليل الأدب',
      'قليلة ادب',
      'قليلة الأدب',
      'قلة ادب',
      'قلة الأدب',
      'افلام قليلة ادب',
      'فيديوهات قليلة الادب',
      'مقاطع قليلة الادب',
      'كلام قليل ادب',
      'من غير هدوم',
      'بدون ملابس',
      'من غير ملابس',
      'بدون هدوم',
      'بنات بدون ملابس',
      'بنات من غير هدوم',
      'ستات من غير هدوم',
      'نساء بدون ملابس',
      'بدون اواعي',
      'من غير اواعي',
      'بنات مصلخات',
      'بنات قالعات',
      'قالعة ملط',
      'بوس ساخن',
      'بوس شفايف',
      'بوس ومص',
      'بوس مص',
      'بوس في الفم',
      'تقبيل شفايف',
      'قبلات ساخنة',
      'مشاهد بوس',
      'مقاطع بوس',
      'بوس احضان',
      'احضان ساخنة',
      'مشاهد ساخنة',
      'لقطات ساخنة',
      'مشاهد ممنوعة',
      'ممنوع من العرض',
      'للكبار فقط',
      'حاجات كبار',
      'حركات كبار',
      'افلام كبار',
      'مقاطع كبار',
      'فيديوهات وسخة',
      'مقاطع وسخة',
      'حاجات وسخة',
      'كلام وسخ',
      'في اوضة النوم',
      'في غرفة النوم',
      'فوق السرير ساخن',
      'على السرير ساخن',
      'ليلة الدخلة',
      'ليلة دخلة',
      'ليله الدخله',
      'دخلة بلدي',
      'فض غشاء',
      'اوضاع الجماع',
      'طريقة الجماع',
      'علاقة زوجية ساخنة',
      'سكس انمي',
      'سكس كرتون',
      'كرتون سكس',
      'عريانة',
      'عريانه',
      'عريانين',
      'مشلحة',
      'مشلحه',
      'مصلخة',
      'مصلخه',
      'مفصخة',
      'مفصخه',
      'تطبيقات +18',
      'تطبيق +18',
      'العاب للكبار',
      'ألعاب للكبار',
      'العاب +18',
      'ألعاب +18',
      'العاب جنسية',
      'ألعاب جنسية',
      'لعبة جنسية',
      'شات للكبار',
      'دردشة +18',
      'بنات لايف ساخن',
      'adult games',
      'sexy games',
      'hookup app',
      'adult dating',
      'strip poker',
      'لايف بنات',
      'لايف بنات ساخن',
      'لايف بنات مثير',
      'بث بنات ساخن',
      'بث مباشر بنات',
      'بثوث بنات ساخنة',
      'شات فيديو بنات',
      'محادثات فيديو عشوائية',
      'فيديو شات عشوائي',
      'دردشة فيديو عشوائية',
      'دردشة فيديو 1v1',
      'فيديو شات 1v1',
      'كاميرات لايف ساخنة',
      'شات كاميرات ساخنة',
      'شات كاميرات مباشر',
      'غرف دردشة خاصة ساخنة',
      'غرف خاصة للكبار',
      'غرف دردشة للكبار',
      'تعارف بنات لايف',
      'تواصل مع جميلات',
      'بنات بالقرب منك لايف',
      'مكالمات فيديو خاصة للكبار',
      'مكالمة فيديو ساخنة',
      'مكالمات بنات ساخنة',
      'لايف مثير',
      'بثوث مثيرة',
      'استعراض لايف ساخن',
      'استعراض كاميرات',
      'رومات صوتية خاصة للكبار',
      'جلسات وناسة لايف',
      'سهرات لايف ساخنة',
      'بثوث تانجو ساخنة',
      'لايفات تانجو ساخنة',
      'تسريبات لايف تانجو',
      'مقاطع تانجو لايف',
      'لايف شات ساخن',
      'شات كبار صوت وصورة',
      'شات تعارف صوت وصورة',
      'رومات خاصة للكبار',
      'غرف كبار',
      'بنات كاميرات',
      'كاميرات بنات',
      'لايفات بنات',
      'شحن كوينز لايف',
      'هدايا لايف ساخنة',
      'شات تعارف كبار',
      'لايف استعراض بنات',
      'تيك توك 18+',
      'تيك توك بدون قيود',
      'تيك توك للكبار',
      'انستغرام بدون قيود',
      'تليجرام بدون قيود',
      'تليجرام للكبار',
      'فك حظر المكالمات للكبار',
      'مشاهدة البثوث بدون قيود',
      'غرف بدون قيود',
      'بث مباشر بدون حظر',
      'live stream girls',
      'live girls hot',
      'hot live stream',
      'video chat girls',
      'random video chat',
      '1v1 video chat',
      'private video call adult',
      'private show cam',
      'cam girls live',
      'live cam show',
      'live chat adult',
      'stranger video chat',
      'meet girls live',
      'adult live stream',
      'uncensored live',
      'uncensored video',
      'uncensored chat',
      'no censorship live',
      'unlimited video calls adult',
      'random video chat with girls',
      'live video call with girls',
      'hot cam chat',
      'dirty cam',
      'adult webcam',
      'live cam girls hot',
      'flirt live chat',
      'hookup video chat',
      'tiktok 18+',
      'telegram 18+',
      'instagram 18+',
      'whatsapp 18+',
      'chamet',
      'poppo',
      'livu',
      'omegle',
      'ometv',
      '1xbet',
      '1x bet',
      'betway',
      'melbet',
      'linebet',
      'bet365',
      'betwinner',
      'mostbet',
      'كازينو',
      'كازينو اونلاين',
      'مراهنات',
      'مراهنات رياضية',
      'لعب قمار',
      'روليت كازينو',
      'روليت',
      'قمار',
      'ماكينات القمار',
      'صالة قمار',
      'بوكر اونلاين',
      'العاب قمار',
      'قمار اونلاين',
      'casino',
      'gambling',
      'betting',
      'poker',
      'casino online',
      'sports betting',
      'slot machine',
      'online poker',
      'roulette casino',
      'قروض سريعة',
      'سلفة سريعة',
      'قرض فوري بدون ضامن',
      'قروض شخصية فورية',
      'سلفة كاش فورية',
      'قروض اونلاين سريعة',
      'instant loan app',
      'payday loan app',
      'quick cash loan',
      'إباحي',
      'اباحي',
      'إباحية',
      'اباحية',
      'جنس',
      'سكس',
      'بورن',
      'نيك',
      'شرموطة',
      'قحبة',
      'قحاب',
      'كحاب',
      'ملط',
      'نسوانجي',
      'تانجو',
      'تانغو',
      'هنتاي',
      'porn',
      'xxx',
      'sex',
      'porno',
      'pornography',
      'pornhub',
      'xvideos',
      'xnxx',
      'xhamster',
      'redtube',
      'youporn',
      'brazzers',
      'spankbang',
      'hentai',
      'rule34',
      'onlyfans',
      'erotic',
      'nsfw',
      'nude',
      'naked',
      'adult video',
      'adult videos',
      'adult movies',
      'sex video',
      'sex videos',
      'sex movie',
      'sex movies',
      'sex tape',
      'hardcore porn',
      'free porn',
      'porn video',
      'porn videos',
      'porn movie',
      'porn movies',
      'xxx video',
      'xxx videos',
      'xxx movie',
      'xxx movies',
      'nude photos',
      'nude pics',
      'nude women',
      'naked girls',
      'naked women',
      'without clothes',
      'no clothes',
      'girls without clothes',
      'women without clothes',
      'hot sex',
      'live sex',
      'cam sex',
      'sex chat',
      'kissing hot',
      'hot kissing',
      'french kiss',
      'lip kiss',
      'kissing in bed',
      'boy and girl kissing',
      'kissing video',
      'bad videos hot',
      'dirty videos',
      'erotic dance',
      'strip dance',
      'striptease',
      'stripper',
      'lap dance',
      'belly dance hot',
      'hot dance',
      'leaked tape',
      'onlyfans leak',
      'onlyfans leaks',
      'leaked nudes',
      'sensual massage',
      'adult cam',
      'live cam girls',
      'webcam sex',
      'dirty chat',
      'dirty talk',
      'explicit video',
      'nsfw video',
      'nsfw clips',
      'sex scandal',
    ];
  }
}
