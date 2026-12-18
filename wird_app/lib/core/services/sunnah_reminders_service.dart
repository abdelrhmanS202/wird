import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../network/api_consumer.dart';
import '../network/dio_consumer.dart';
import '../utils/hijri_date_helper.dart';

class SunnahRemindersConfig {
  final bool mondayThursdayEnabled;
  final bool whiteDaysEnabled;
  final bool fridayEveEnabled;
  final bool suhoorEnabled;
  final int suhoorMinutesBeforeFajr;
  final String eveningReminderTime; // HH:mm
  final bool kahfFridayEnabled;
  final bool arafahAshuraEnabled;
  final bool khatmahDailyReminderEnabled;
  final bool wirdOverdueReminderEnabled;

  const SunnahRemindersConfig({
    this.mondayThursdayEnabled = true,
    this.whiteDaysEnabled = true,
    this.fridayEveEnabled = true,
    this.suhoorEnabled = true,
    this.suhoorMinutesBeforeFajr = 45,
    this.eveningReminderTime = '21:00',
    this.kahfFridayEnabled = true,
    this.arafahAshuraEnabled = true,
    this.khatmahDailyReminderEnabled = true,
    this.wirdOverdueReminderEnabled = true,
  });

  SunnahRemindersConfig copyWith({
    bool? mondayThursdayEnabled,
    bool? whiteDaysEnabled,
    bool? fridayEveEnabled,
    bool? suhoorEnabled,
    int? suhoorMinutesBeforeFajr,
    String? eveningReminderTime,
    bool? kahfFridayEnabled,
    bool? arafahAshuraEnabled,
    bool? khatmahDailyReminderEnabled,
    bool? wirdOverdueReminderEnabled,
  }) {
    return SunnahRemindersConfig(
      mondayThursdayEnabled: mondayThursdayEnabled ?? this.mondayThursdayEnabled,
      whiteDaysEnabled: whiteDaysEnabled ?? this.whiteDaysEnabled,
      fridayEveEnabled: fridayEveEnabled ?? this.fridayEveEnabled,
      suhoorEnabled: suhoorEnabled ?? this.suhoorEnabled,
      suhoorMinutesBeforeFajr: suhoorMinutesBeforeFajr ?? this.suhoorMinutesBeforeFajr,
      eveningReminderTime: eveningReminderTime ?? this.eveningReminderTime,
      kahfFridayEnabled: kahfFridayEnabled ?? this.kahfFridayEnabled,
      arafahAshuraEnabled: arafahAshuraEnabled ?? this.arafahAshuraEnabled,
      khatmahDailyReminderEnabled: khatmahDailyReminderEnabled ?? this.khatmahDailyReminderEnabled,
      wirdOverdueReminderEnabled: wirdOverdueReminderEnabled ?? this.wirdOverdueReminderEnabled,
    );
  }
}

class HomeSunnahBanner {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool isKhatmahAction;
  final bool isAlert;

  const HomeSunnahBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.isKhatmahAction = false,
    this.isAlert = false,
  });
}

class SunnahRemindersService {
  SunnahRemindersService._();
  static final SunnahRemindersService instance = SunnahRemindersService._();

  static const String _kMonThu = 'sunnah_monday_thursday_enabled';
  static const String _kWhiteDays = 'sunnah_white_days_enabled';
  static const String _kFridayEve = 'sunnah_friday_eve_enabled';
  static const String _kSuhoor = 'sunnah_suhoor_enabled';
  static const String _kSuhoorMins = 'sunnah_suhoor_minutes_before_fajr';
  static const String _kEveningTime = 'sunnah_evening_reminder_time';
  static const String _kKahf = 'sunnah_kahf_friday_enabled';
  static const String _kArafahAshura = 'sunnah_arafah_ashura_enabled';
  static const String _kKhatmahDaily = 'khatmah_daily_reminder_enabled';
  static const String _kWirdOverdue = 'wird_overdue_reminder_enabled';

  Future<SunnahRemindersConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return SunnahRemindersConfig(
      mondayThursdayEnabled: prefs.getBool(_kMonThu) ?? true,
      whiteDaysEnabled: prefs.getBool(_kWhiteDays) ?? true,
      fridayEveEnabled: prefs.getBool(_kFridayEve) ?? true,
      suhoorEnabled: prefs.getBool(_kSuhoor) ?? true,
      suhoorMinutesBeforeFajr: prefs.getInt(_kSuhoorMins) ?? 45,
      eveningReminderTime: prefs.getString(_kEveningTime) ?? '21:00',
      kahfFridayEnabled: prefs.getBool(_kKahf) ?? true,
      arafahAshuraEnabled: prefs.getBool(_kArafahAshura) ?? true,
      khatmahDailyReminderEnabled: prefs.getBool(_kKhatmahDaily) ?? true,
      wirdOverdueReminderEnabled: prefs.getBool(_kWirdOverdue) ?? true,
    );
  }

  Future<void> applyFromBackendMap(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    if (data['sunnah_monday_thursday_enabled'] is bool) {
      await prefs.setBool(_kMonThu, data['sunnah_monday_thursday_enabled'] as bool);
    }
    if (data['sunnah_white_days_enabled'] is bool) {
      await prefs.setBool(_kWhiteDays, data['sunnah_white_days_enabled'] as bool);
    }
    if (data['sunnah_friday_eve_enabled'] is bool) {
      await prefs.setBool(_kFridayEve, data['sunnah_friday_eve_enabled'] as bool);
    }
    if (data['sunnah_suhoor_enabled'] is bool) {
      await prefs.setBool(_kSuhoor, data['sunnah_suhoor_enabled'] as bool);
    }
    if (data['sunnah_suhoor_minutes_before_fajr'] is num) {
      await prefs.setInt(
        _kSuhoorMins,
        (data['sunnah_suhoor_minutes_before_fajr'] as num).toInt(),
      );
    }
    final eveningTime = data['sunnah_evening_reminder_time']?.toString();
    if (eveningTime != null && eveningTime.isNotEmpty) {
      await prefs.setString(_kEveningTime, eveningTime);
    }
    if (data['sunnah_kahf_friday_enabled'] is bool) {
      await prefs.setBool(_kKahf, data['sunnah_kahf_friday_enabled'] as bool);
    }
    if (data['sunnah_arafah_ashura_enabled'] is bool) {
      await prefs.setBool(_kArafahAshura, data['sunnah_arafah_ashura_enabled'] as bool);
    }
    if (data['khatmah_daily_reminder_enabled'] is bool) {
      await prefs.setBool(_kKhatmahDaily, data['khatmah_daily_reminder_enabled'] as bool);
    }
    if (data['wird_overdue_reminder_enabled'] is bool) {
      await prefs.setBool(_kWirdOverdue, data['wird_overdue_reminder_enabled'] as bool);
    }
  }

  Future<void> save(SunnahRemindersConfig config, {ApiConsumer? apiConsumer}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kMonThu, config.mondayThursdayEnabled);
    await prefs.setBool(_kWhiteDays, config.whiteDaysEnabled);
    await prefs.setBool(_kFridayEve, config.fridayEveEnabled);
    await prefs.setBool(_kSuhoor, config.suhoorEnabled);
    await prefs.setInt(_kSuhoorMins, config.suhoorMinutesBeforeFajr);
    await prefs.setString(_kEveningTime, config.eveningReminderTime);
    await prefs.setBool(_kKahf, config.kahfFridayEnabled);
    await prefs.setBool(_kArafahAshura, config.arafahAshuraEnabled);
    await prefs.setBool(_kKhatmahDaily, config.khatmahDailyReminderEnabled);
    await prefs.setBool(_kWirdOverdue, config.wirdOverdueReminderEnabled);

    if (apiConsumer != null) {
      final hasAuth = apiConsumer is! DioConsumer ||
          (apiConsumer.client.options.headers['Authorization']?.toString().isNotEmpty ?? false);
      if (hasAuth) {
        try {
          await apiConsumer.put(
            ApiEndpoints.prayerSettings,
            body: {
              'sunnah_monday_thursday_enabled': config.mondayThursdayEnabled,
              'sunnah_white_days_enabled': config.whiteDaysEnabled,
              'sunnah_friday_eve_enabled': config.fridayEveEnabled,
              'sunnah_suhoor_enabled': config.suhoorEnabled,
              'sunnah_suhoor_minutes_before_fajr': config.suhoorMinutesBeforeFajr,
              'sunnah_evening_reminder_time': config.eveningReminderTime,
              'sunnah_kahf_friday_enabled': config.kahfFridayEnabled,
              'sunnah_arafah_ashura_enabled': config.arafahAshuraEnabled,
              'khatmah_daily_reminder_enabled': config.khatmahDailyReminderEnabled,
              'wird_overdue_reminder_enabled': config.wirdOverdueReminderEnabled,
            },
          );
        } catch (_) {}
      }
    }
  }

  /// Generates dynamic, zero-fake contextual banners for the Home Dashboard.
  List<HomeSunnahBanner> getActiveHomeBanners(
    SunnahRemindersConfig config, {
    bool hasActiveKhatmah = false,
    bool khatmahDoneToday = false,
    int khatmahRemainingPages = 0,
    int overdueWirdCount = 0,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final tomorrow = current.add(const Duration(days: 1));
    final hijriToday = HijriDateHelper.fromGregorian(current);
    final hijriTomorrow = HijriDateHelper.fromGregorian(tomorrow);
    final banners = <HomeSunnahBanner>[];

    // 1. Tomorrow is Monday or Thursday fasting
    if (config.mondayThursdayEnabled) {
      if (tomorrow.weekday == DateTime.monday) {
        banners.add(const HomeSunnahBanner(
          id: 'mon_fast',
          title: 'غداً صيام الإثنين 🌙',
          subtitle: 'تُعرض الأعمال على الله في الإثنين والخميس.. لا تنسَ النية والسحور',
          icon: Icons.alarm_rounded,
          accentColor: Color(0xFFC62828),
          isAlert: true,
        ));
      } else if (tomorrow.weekday == DateTime.thursday) {
        banners.add(const HomeSunnahBanner(
          id: 'thu_fast',
          title: 'غداً صيام الخميس 🌙',
          subtitle: 'تُعرض الأعمال على الله في الإثنين والخميس.. هيّئ نيتك للسحور',
          icon: Icons.alarm_rounded,
          accentColor: Color(0xFFC62828),
          isAlert: true,
        ));
      }
    }

    // 2. White Days (13, 14, 15 Hijri)
    if (config.whiteDaysEnabled) {
      if (hijriTomorrow.day == 13) {
        banners.add(HomeSunnahBanner(
          id: 'white_days_eve',
          title: 'غداً تبدأ الأيام البيض (${hijriTomorrow.monthArabicName}) ✨',
          subtitle: '«صيام ثلاثة أيام من كل شهر صيام الدهر» • لا تنسَ النية والسحور',
          icon: Icons.alarm_rounded,
          accentColor: const Color(0xFFC62828),
          isAlert: true,
        ));
      } else if (hijriToday.isWhiteDay) {
        banners.add(HomeSunnahBanner(
          id: 'white_day_today',
          title: 'اليوم ${hijriToday.day} ${hijriToday.monthArabicName} (الأيام البيض) 🌕',
          subtitle: 'تقبّل الله صيامك • صيام الأيام البيض كصيام الدهر كله',
          icon: Icons.brightness_7_rounded,
          accentColor: const Color(0xFFD97706),
        ));
      }
    }

    // 3. Arafah & Ashura
    if (config.arafahAshuraEnabled) {
      if (hijriTomorrow.isArafah) {
        banners.add(const HomeSunnahBanner(
          id: 'arafah_eve',
          title: 'غداً يوم عرفة 🕋',
          subtitle: 'صيامه يكفّر السنة الماضية والباقية.. لا تنسَ السحور والدعاء',
          icon: Icons.alarm_rounded,
          accentColor: Color(0xFFC62828),
          isAlert: true,
        ));
      } else if (hijriTomorrow.isAshura) {
        banners.add(HomeSunnahBanner(
          id: 'ashura_eve',
          title: 'غداً ${hijriTomorrow.day == 9 ? "تاسوعاء" : "عاشوراء"} (${hijriTomorrow.day} محرم) 🌙',
          subtitle: 'صيامه يكفّر ذنوب سنة ماضية.. لا تنسَ النية والسحور',
          icon: Icons.alarm_rounded,
          accentColor: const Color(0xFFC62828),
          isAlert: true,
        ));
      }
    }

    // 4. Thursday evening (Friday Eve) or Friday
    if (config.fridayEveEnabled && current.weekday == DateTime.thursday) {
      banners.add(const HomeSunnahBanner(
        id: 'friday_eve',
        title: 'بكرة الجمعة • ليلة الجمعة المباركة 🌸',
        subtitle: 'أكثروا من الصلاة على النبي ﷺ وهيّئوا أنفسكم لسورة الكهف',
        icon: Icons.auto_awesome_rounded,
        accentColor: Color(0xFF8E24AA),
      ));
    } else if (config.kahfFridayEnabled && current.weekday == DateTime.friday) {
      banners.add(const HomeSunnahBanner(
        id: 'friday_kahf',
        title: 'جمعة مباركة 🌸',
        subtitle: 'لا تنسَ قراءة سورة الكهف والإكثار من الصلاة على النبي ﷺ وساعة الاستجابة',
        icon: Icons.menu_book_rounded,
        accentColor: Color(0xFF0E6B4B),
      ));
    }

    // 5. Khatmah today reminder
    if (config.khatmahDailyReminderEnabled &&
        hasActiveKhatmah &&
        !khatmahDoneToday &&
        khatmahRemainingPages > 0) {
      banners.add(HomeSunnahBanner(
        id: 'khatmah_today',
        title: 'ورد ختمتك اليوم 📖',
        subtitle: 'باقي لك $khatmahRemainingPages صفحات لإتمام ورد الختمة اليوم',
        icon: Icons.menu_book_rounded,
        accentColor: const Color(0xFF1565C0),
        isKhatmahAction: true,
      ));
    }

    // 6. Overdue Wird reminder
    if (config.wirdOverdueReminderEnabled && overdueWirdCount > 0) {
      banners.add(HomeSunnahBanner(
        id: 'wird_overdue',
        title: 'لديك $overdueWirdCount ورد لم يكتمل بعد ⏰',
        subtitle: 'بادر بإتمام أورادك اليومية ولو باليسير',
        icon: Icons.alarm_rounded,
        accentColor: const Color(0xFFC62828),
        isAlert: true,
      ));
    }

    // 7. Time-aware Nawafil reminders (Duha & Witr/Qiyam)
    final hour = current.hour;
    if (hour >= 6 && hour < 12) {
      banners.add(const HomeSunnahBanner(
        id: 'sunnah_duha',
        title: 'سنة صلاة الضحى (صلاة الأوابين) ☀️',
        subtitle: 'ركعتان تجزئان عن صدقة كل مفصل في بدنك (360 صدقة)',
        icon: Icons.wb_sunny_rounded,
        accentColor: Color(0xFFD97706),
      ));
    } else if (hour >= 20 || hour < 4) {
      banners.add(const HomeSunnahBanner(
        id: 'sunnah_witr',
        title: 'سنة الوتر وقيام الليل 🌙',
        subtitle: '«اجعلوا آخر صلاتكم بالليل وتراً» • شرف المؤمن قيامه بالليل',
        icon: Icons.nights_stay_rounded,
        accentColor: Color(0xFF0E6B4B),
      ));
    }

    return banners;
  }
}
