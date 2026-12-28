import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/general_dhikr_service.dart';
import '../../../core/services/hadith_treasures_service.dart';
import '../../../core/services/permission_manager_service.dart';
import '../../../core/services/sunnah_reminders_service.dart';
import '../../../core/utils/hijri_date_helper.dart';
import '../../adhkar/presentation/controllers/adhkar_audio_controller.dart';
import '../../hadith/data/datasources/hadith_treasures_data.dart';
import '../../wird_manager/domain/entities/wird_entity.dart';
import '../data/models/prayer_times_model.dart';
import '../data/services/prayer_sound_cache_service.dart';
import '../data/services/prayer_times_service.dart';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse details) {
  final sendPort = IsolateNameServer.lookupPortByName('adhkar_audio_port');
  if (sendPort != null && details.actionId != null) {
    sendPort.send(details.actionId);
  }
}

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  factory NotificationService() => instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  static const String azanChannelId = 'wird_azan_channel_v2';
  static const String prePrayerChannelId = 'wird_pre_prayer_channel';
  static const String wirdChannelId = 'wird_routine_channel';
  static const String generalDhikrChannelId = 'wird_general_dhikr_channel';
  static const Map<String, String> generalDhikrQuranSounds = {
    'quran_salawat_dosari': 'تذكير عام (آية الصلاة على النبي - الدوسري)',
    'quran_salawat_minshawi': 'تذكير عام (آية الصلاة على النبي - المنشاوي)',
    'quran_tatmain': 'تذكير عام (ألا بذكر الله تطمئن القلوب)',
    'quran_subata': 'تذكير عام (وجعلنا نومكم سباتا)',
    'quran_bismillah': 'تذكير عام (بسم الله الرحمن الرحيم)',
    'quran_alhamdulillah': 'تذكير عام (الحمد لله رب العالمين)',
    'quran_ikhlas': 'تذكير عام (قل هو الله أحد)',
    'quran_inshirah': 'تذكير عام (ألم نشرح لك صدرك)',
  };
  static const String fridaySalawatYaaimsaleChannelId = 'wird_friday_salawat_mohamed_v2';
  static const String fridaySalawatDosariChannelId = 'wird_friday_salawat_dosari_v1';
  static const String fridaySalawatMinshawiChannelId = 'wird_friday_salawat_minshawi_v1';
  static const String sunnahRemindersChannelId = 'wird_sunnah_reminders_channel_v1';
  static const String hadithTreasuresChannelId = 'wird_hadith_treasures_channel_v1';
  static const String protectionAlertChannelId = 'wird_protection_alert_channel';
  static const String adhkarAudioChannelId = 'wird_adhkar_media_channel';
  /// Adds exactly 1 local calendar day (safe across DST transitions unlike Duration(days: 1)).
  static DateTime _addCalendarDay(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day + 1, dt.hour, dt.minute, dt.second, dt.millisecond);

  static const int adhkarAudioNotificationId = 8888;
  Future<void>? _initFuture;

  /// Returns the device's IANA timezone name (e.g. 'Africa/Cairo') on Android & iOS.
  Future<String?> getDeviceTimezoneName() async {
    if (kIsWeb) return null;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        const channel = MethodChannel('com.wird.app/system_permissions');
        final deviceTz = await channel.invokeMethod<String>('getDeviceTimezone');
        if (deviceTz != null && deviceTz.isNotEmpty) {
          return deviceTz;
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> init() {
    if (_isInitialized) return Future.value();
    if (_initFuture != null) return _initFuture!;
    late final Future<void> future;
    future = _performInit().whenComplete(() {
      if (identical(_initFuture, future)) {
        _initFuture = null;
      }
    });
    _initFuture = future;
    return future;
  }

  Future<void> _performInit() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      _isInitialized = true;
      return;
    }

    tz.initializeTimeZones();
    try {
      final prefs = await SharedPreferences.getInstance();
      String? resolvedTz = await getDeviceTimezoneName();
      if (resolvedTz != null && resolvedTz.isNotEmpty) {
        await prefs.setString('USER_TIMEZONE', resolvedTz);
      }
      resolvedTz ??= prefs.getString('USER_TIMEZONE');

      if (resolvedTz != null && tz.timeZoneDatabase.locations.containsKey(resolvedTz)) {
        tz.setLocalLocation(tz.getLocation(resolvedTz));
      } else {
        final now = DateTime.now();
        bool matched = false;
        for (final loc in tz.timeZoneDatabase.locations.values) {
          if (loc.currentTimeZone.offset == now.timeZoneOffset) {
            tz.setLocalLocation(loc);
            matched = true;
            break;
          }
        }
        if (!matched && tz.timeZoneDatabase.locations.containsKey('Africa/Cairo')) {
          tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
        }
      }
    } catch (_) {}

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    // Request permissions explicitly during onboarding/user action rather than on cold app start
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    // Setup Isolate port for background notification actions
    final port = ReceivePort();
    IsolateNameServer.removePortNameMapping('adhkar_audio_port');
    IsolateNameServer.registerPortWithName(port.sendPort, 'adhkar_audio_port');
    port.listen((action) {
      if (action is String) {
        _executeAudioAction(action);
      }
    });

    await _notifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        if (details.actionId != null) {
          _executeAudioAction(details.actionId!);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    if (!kIsWeb && Platform.isAndroid) {
      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      // Delete legacy channels if existed
      try {
        await androidPlugin?.deleteNotificationChannel(channelId: 'wird_azan_channel');
        await androidPlugin?.deleteNotificationChannel(channelId: 'wird_friday_salawat_yaaimsale_v1');
        await androidPlugin?.deleteNotificationChannel(channelId: 'wird_friday_salawat_alafasy_v1');
      } catch (_) {}

      // Create high-importance Android Channels
      const azanChannel = AndroidNotificationChannel(
        azanChannelId,
        'أذان الصلوات المفروضة',
        description: 'إشعارات الأذان ودخول أوقات الصلاة بصوت الأذان',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('azan'),
        enableVibration: true,
      );

      const prePrayerChannel = AndroidNotificationChannel(
        prePrayerChannelId,
        'تنبيه الاستعداد للصلاة',
        description: 'تنبيه مبكر قبل موعد الصلاة بربع ساعة للاستعداد والوضوء',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      const wirdChannel = AndroidNotificationChannel(
        wirdChannelId,
        'تنبيهات الأوراد اليومية',
        description: 'تنبيهات الأوراد المجدولة مع رنين واهتزاز عالي التنبيه',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      const adhkarMediaChannel = AndroidNotificationChannel(
        adhkarAudioChannelId,
        'مشغل صوتيات الأذكار',
        description: 'التحكم في تشغيل أذكار الصباح والمساء من شريط الإشعارات',
        importance: Importance.low,
        playSound: false,
        enableVibration: false,
        showBadge: false,
      );

      const generalDhikrChannel = AndroidNotificationChannel(
        generalDhikrChannelId,
        'التذكير العام بالله والأذكار',
        description: 'تذكيرات دورية هادئة بذكر الله طوال اليوم',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      );

      const fridaySalawatYaaimsaleChannel = AndroidNotificationChannel(
        fridaySalawatYaaimsaleChannelId,
        'تذكير يوم الجمعة (صلِّ على محمد)',
        description: 'تذكير دوري بالصلاة على النبي ﷺ ليلة ويوم الجمعة',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('sle_ai_mohmed'),
        enableVibration: true,
      );

      const fridaySalawatDosariChannel = AndroidNotificationChannel(
        fridaySalawatDosariChannelId,
        'تذكير يوم الجمعة (ياسر الدوسري)',
        description: 'تذكير دوري بآية الصلاة على النبي ﷺ بصوت الشيخ ياسر الدوسري',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('quran_salawat_dosari'),
        enableVibration: true,
      );

      const fridaySalawatMinshawiChannel = AndroidNotificationChannel(
        fridaySalawatMinshawiChannelId,
        'تذكير يوم الجمعة (المنشاوي)',
        description: 'تذكير دوري بآية الصلاة على النبي ﷺ بصوت الشيخ محمد صديق المنشاوي',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('quran_salawat_minshawi'),
        enableVibration: true,
      );

      const sunnahRemindersChannel = AndroidNotificationChannel(
        sunnahRemindersChannelId,
        'تنبيهات السنن والصيام والختمة',
        description: 'تذكيرات صيام الاثنين والخميس والأيام البيض والسحور والختمة',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      const hadithTreasuresChannel = AndroidNotificationChannel(
        hadithTreasuresChannelId,
        'كنوز الحسنات وأحاديث الذكر',
        description: 'تذكيرات بأحاديث فضل الذكر قبل الشروق والغروب وحديث الحسنات اليومي',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      );

      const protectionAlertChannel = AndroidNotificationChannel(
        protectionAlertChannelId,
        'تنبيهات الحماية من الفتن',
        description: 'إشعارات الحماية والوقاية من المواقع والمحتوى المحظور',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      await androidPlugin?.createNotificationChannel(azanChannel);
      await androidPlugin?.createNotificationChannel(prePrayerChannel);
      await androidPlugin?.createNotificationChannel(wirdChannel);
      await androidPlugin?.createNotificationChannel(generalDhikrChannel);
      for (final entry in generalDhikrQuranSounds.entries) {
        await androidPlugin?.createNotificationChannel(
          AndroidNotificationChannel(
            'wird_general_dhikr_${entry.key}_v1',
            entry.value,
            description: 'تذكيرات دورية بذكر الله مع تلاوة قرآنية',
            importance: Importance.defaultImportance,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(entry.key),
            enableVibration: true,
          ),
        );
      }
      await androidPlugin?.createNotificationChannel(fridaySalawatYaaimsaleChannel);
      await androidPlugin?.createNotificationChannel(fridaySalawatDosariChannel);
      await androidPlugin?.createNotificationChannel(fridaySalawatMinshawiChannel);
      await androidPlugin?.createNotificationChannel(sunnahRemindersChannel);
      await androidPlugin?.createNotificationChannel(hadithTreasuresChannel);
      await androidPlugin?.createNotificationChannel(protectionAlertChannel);
      await androidPlugin?.createNotificationChannel(adhkarMediaChannel);
    }

    _isInitialized = true;
  }

  /// Schedules both the Azan alert and the 15-minute Pre-Prayer alert for all 5 daily prayers
  Future<void> scheduleDailyPrayers({
    required PrayerTimesModel timings,
    bool enableAzan = true,
    bool enablePreAlert = true,
    int preAlertMinutes = 15,
    PrayerTimesService? prayerService,
  }) async {
    await init();

    final prayers = [
      {'id': 101, 'key': 'fajr', 'name': 'الفجر', 'time': timings.getPrayerDateTime('fajr')},
      {'id': 102, 'key': 'dhuhr', 'name': 'الظهر', 'time': timings.getPrayerDateTime('dhuhr')},
      {'id': 103, 'key': 'asr', 'name': 'العصر', 'time': timings.getPrayerDateTime('asr')},
      {'id': 104, 'key': 'maghrib', 'name': 'المغرب', 'time': timings.getPrayerDateTime('maghrib')},
      {'id': 105, 'key': 'isha', 'name': 'العشاء', 'time': timings.getPrayerDateTime('isha')},
    ];

    final now = DateTime.now();
    final service = prayerService ?? PrayerTimesService(prefs: await SharedPreferences.getInstance());

    if (!kIsWeb && Platform.isAndroid) {

      // Cancel legacy flutter_local_notifications prayer IDs to prevent duplicate audio
      for (final p in prayers) {
        final prayerId = p['id'] as int;
        try {
          await cancel(prayerId);
          await cancel(prayerId + 1000);
        } catch (_) {}
      }

      final List<Map<String, dynamic>> nativeAlarms = [];

      for (final p in prayers) {
        final prayerId = p['id'] as int;
        final prayerKey = p['key'] as String;
        final prayerName = p['name'] as String;
        var prayerTime = p['time'] as DateTime;

        // Roll forward to tomorrow if today's prayer time has already passed (DST-safe)
        if (!prayerTime.isAfter(now)) {
          prayerTime = _addCalendarDay(prayerTime);
        }

        if (enablePreAlert) {
          var preAlertTime = prayerTime.subtract(Duration(minutes: preAlertMinutes));
          if (!preAlertTime.isAfter(now)) {
            preAlertTime = _addCalendarDay(preAlertTime);
          }
          nativeAlarms.add({
            'id': prayerId + 1000,
            'triggerAtMillis': preAlertTime.millisecondsSinceEpoch,
            'prayerKey': prayerKey,
            'prayerName': prayerName,
            'city': timings.city,
            'isPreAlert': true,
            'preMinutes': preAlertMinutes,
          });
        }

        if (enableAzan && service.isAzanEnabledForPrayer(prayerKey)) {
          nativeAlarms.add({
            'id': prayerId,
            'triggerAtMillis': prayerTime.millisecondsSinceEpoch,
            'prayerKey': prayerKey,
            'prayerName': prayerName,
            'city': timings.city,
            'isPreAlert': false,
            'preMinutes': preAlertMinutes,
          });
        }
      }

      final azanRes = await PrayerSoundCacheService.instance.resolveAzanSound(
        service,
        downloadIfMissing: false,
      );
      final fajrAzanRes = await PrayerSoundCacheService.instance.resolveFajrAzanSound(
        service,
        downloadIfMissing: false,
      );
      final preRes = await PrayerSoundCacheService.instance.resolvePreSound(
        service,
        downloadIfMissing: false,
      );
      final fajrPreRes = await PrayerSoundCacheService.instance.resolveFajrPreSound(
        service,
        downloadIfMissing: false,
      );

      await PermissionManagerService.instance.schedulePrayerAlarms(
        alarms: nativeAlarms,
        azanSoundPath: azanRes.filePath,
        azanFallbackRaw: azanRes.fallbackRawName,
        azanSoundMode: azanRes.soundMode,
        fajrAzanSoundPath: fajrAzanRes.filePath,
        fajrAzanFallbackRaw: fajrAzanRes.fallbackRawName,
        fajrAzanSoundMode: fajrAzanRes.soundMode,
        preSoundPath: preRes.filePath,
        preFallbackRaw: preRes.fallbackRawName,
        preSoundMode: preRes.soundMode,
        fajrPreSoundPath: fajrPreRes.filePath,
        fajrPreFallbackRaw: fajrPreRes.fallbackRawName,
        fajrPreSoundMode: fajrPreRes.soundMode,
        ringOnSilent: service.isRingOnSilentEnabled,
        flipToSilence: service.isFlipToSilenceEnabled,
      );

      // Cache remote Adhan / Fajr / Pre-prayer MP3s in background and sync to native once ready
      if ((azanRes.filePath.isEmpty && azanRes.soundMode == 'audio') ||
          (fajrAzanRes.filePath.isEmpty && service.isFajrSpecialAzanEnabled) ||
          (preRes.filePath.isEmpty && preRes.soundMode == 'audio') ||
          (fajrPreRes.filePath.isEmpty && fajrPreRes.soundMode == 'audio')) {
        Future(() async {
          await syncPrayerSoundConfigs(prayerService: service);
        });
      }
    } else {
      for (final p in prayers) {
        final prayerId = p['id'] as int;
        final prayerKey = p['key'] as String;
        final prayerName = p['name'] as String;
        var prayerTime = p['time'] as DateTime;
        if (!prayerTime.isAfter(now)) {
          prayerTime = _addCalendarDay(prayerTime);
        }

        // 1. Pre-Prayer Reminder (15 minutes before)
        if (enablePreAlert) {
          var preAlertTime = prayerTime.subtract(Duration(minutes: preAlertMinutes));
          if (!preAlertTime.isAfter(now)) {
            preAlertTime = preAlertTime.add(const Duration(days: 1));
          }
          final tzPreAlertTime = tz.TZDateTime.from(preAlertTime, tz.local);
          try {
            await _notifications.zonedSchedule(
              id: prayerId + 1000,
              title: 'اقتربت صلاة $prayerName',
              body: 'بقي $preAlertMinutes دقيقة على أذان $prayerName.. تأهب بالوضوء والاستعداد',
              scheduledDate: tzPreAlertTime,
              notificationDetails: const NotificationDetails(
                iOS: DarwinNotificationDetails(
                  presentAlert: true,
                  presentSound: true,
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
          } catch (_) {}
        } else {
          try {
            await cancel(prayerId + 1000);
          } catch (_) {}
        }

        // 2. Exact Prayer Azan Alert
        if (enableAzan && service.isAzanEnabledForPrayer(prayerKey)) {
          final tzPrayerTime = tz.TZDateTime.from(prayerTime, tz.local);
          try {
            await _notifications.zonedSchedule(
              id: prayerId,
              title: 'حان الآن أذان صلاة $prayerName',
              body: 'حي على الصلاة.. حي على الفلاح • أذان $prayerName حسب توقيت ${timings.city}',
              scheduledDate: tzPrayerTime,
              notificationDetails: const NotificationDetails(
                iOS: DarwinNotificationDetails(
                  presentAlert: true,
                  presentSound: true,
                  sound: 'azan.mp3',
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
          } catch (_) {}
        } else {
          try {
            await cancel(prayerId);
          } catch (_) {}
        }
      }
    }

    // Save prayer windows and sync to native social guard
    try {
      final List<Map<String, dynamic>> prayerWindows = prayers.map((p) {
        final time = p['time'] as DateTime;
        return {
          'name': 'صلاة ${p['name']}',
          'hour': time.hour,
          'minute': time.minute,
          'durationMinutes': 30,
        };
      }).toList();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_prayer_windows_json', jsonEncode(prayerWindows));
      final blockDuringPrayer = prefs.getBool('wird_block_social_during_prayer') ?? true;
      final blockDuringWird = prefs.getBool('wird_block_social_during_wird') ?? true;
      final intervalMinutes = (prefs.getInt('wird_social_reminder_interval_minutes') ?? 15).clamp(1, 40);

      await PermissionManagerService.instance.updateSocialGuardConfig(
        blockDuringWird: blockDuringWird,
        blockDuringPrayer: blockDuringPrayer,
        reminderIntervalMinutes: intervalMinutes,
        prayerWindows: prayerWindows,
      );
    } catch (_) {}
  }

  /// Resolves, caches (if remote), and syncs Adhan & Pre-Prayer sound settings to Android native.
  Future<void> syncPrayerSoundConfigs({PrayerTimesService? prayerService}) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final service = prayerService ?? PrayerTimesService(prefs: prefs);
      final azanRes = await PrayerSoundCacheService.instance.resolveAzanSound(
        service,
        downloadIfMissing: true,
      );
      final fajrAzanRes = await PrayerSoundCacheService.instance.resolveFajrAzanSound(
        service,
        downloadIfMissing: true,
      );
      final preRes = await PrayerSoundCacheService.instance.resolvePreSound(
        service,
        downloadIfMissing: true,
      );
      final fajrPreRes = await PrayerSoundCacheService.instance.resolveFajrPreSound(
        service,
        downloadIfMissing: true,
      );
      await PermissionManagerService.instance.updatePrayerSoundConfig(
        azanSoundPath: azanRes.filePath,
        azanFallbackRaw: azanRes.fallbackRawName,
        azanSoundMode: azanRes.soundMode,
        fajrAzanSoundPath: fajrAzanRes.filePath,
        fajrAzanFallbackRaw: fajrAzanRes.fallbackRawName,
        fajrAzanSoundMode: fajrAzanRes.soundMode,
        preSoundPath: preRes.filePath,
        preFallbackRaw: preRes.fallbackRawName,
        preSoundMode: preRes.soundMode,
        fajrPreSoundPath: fajrPreRes.filePath,
        fajrPreFallbackRaw: fajrPreRes.fallbackRawName,
        fajrPreSoundMode: fajrPreRes.soundMode,
        ringOnSilent: service.isRingOnSilentEnabled,
        flipToSilence: service.isFlipToSilenceEnabled,
      );
    } catch (_) {}
  }

  /// Schedules a custom Wird reminder at a specific DateTime with full sound and ringing
  Future<void> scheduleWirdReminder({
    required int id,
    required String title,
    required DateTime targetTime,
    String? body,
  }) async {
    await init();
    if (targetTime.isBefore(DateTime.now())) return;

    final tzTarget = tz.TZDateTime.from(targetTime, tz.local);
    try {
      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body ?? 'حان وقت الورد، بارك الله في أوقاتك وأعانك على ذكره ✨',
        scheduledDate: tzTarget,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            wirdChannelId,
            'تنبيهات الأوراد اليومية',
            channelDescription: 'تنبيهات الأوراد المجدولة مع رنين واهتزاز عالي التنبيه',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            playSound: true,
            enableVibration: true,
            color: Color(0xFF083B29),
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {}
  }

  ({int hour, int minute})? _resolveWirdTime(
    WirdEntity wird,
    List<Map<String, dynamic>> prayerWindows,
  ) {
    if (wird.scheduleType == 'fixed_time' &&
        wird.fixedTime != null &&
        wird.fixedTime!.contains(':')) {
      final parts = wird.fixedTime!.split(':');
      final hour = int.tryParse(parts[0].trim());
      final minute = int.tryParse(parts[1].trim());
      if (hour != null && minute != null) {
        return (hour: hour, minute: minute);
      }
      return null;
    }

    if (wird.scheduleType == 'prayer_linked' && wird.prayerName != null) {
      final rawName = wird.prayerName!.trim().toLowerCase();
      String? arabicKey;
      if (rawName.contains('fajr') || rawName.contains('فجر')) {
        arabicKey = 'فجر';
      } else if (rawName.contains('dhuhr') || rawName.contains('ظهر')) {
        arabicKey = 'ظهر';
      } else if (rawName.contains('asr') || rawName.contains('عصر')) {
        arabicKey = 'عصر';
      } else if (rawName.contains('maghrib') || rawName.contains('مغرب')) {
        arabicKey = 'مغرب';
      } else if (rawName.contains('isha') || rawName.contains('عشاء')) {
        arabicKey = 'عشاء';
      }
      if (arabicKey == null) return null;

      for (final pw in prayerWindows) {
        final pwName = (pw['name'] ?? '').toString();
        if (pwName.contains(arabicKey)) {
          final pHour = pw['hour'] as int?;
          final pMinute = pw['minute'] as int?;
          if (pHour != null && pMinute != null) {
            final totalMin =
                ((pHour * 60 + pMinute + wird.offsetMinutes) % 1440 + 1440) % 1440;
            return (hour: totalMin ~/ 60, minute: totalMin % 60);
          }
        }
      }
    }
    return null;
  }

  /// Automatically schedules ringing alarms and overdue reminders for all active wirds
  Future<void> scheduleWirds(List<WirdEntity> wirds) async {
    await init();
    final now = DateTime.now();

    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> customConfigs = {};
    try {
      final rawCfg = prefs.getString('wird_custom_configs_json');
      if (rawCfg != null && rawCfg.isNotEmpty) {
        customConfigs = Map<String, dynamic>.from(jsonDecode(rawCfg) as Map);
      }
    } catch (_) {}

    List<Map<String, dynamic>> prayerWindows = [];
    final cachedPrayersStr = prefs.getString('cached_prayer_windows_json');
    if (cachedPrayersStr != null) {
      try {
        prayerWindows = (jsonDecode(cachedPrayersStr) as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } catch (_) {}
    }

    final List<Map<String, dynamic>> windows = [];

    for (final wird in wirds) {
      final isSleepWird = wird.type == 'sleep';
      if (!wird.isActive || !wird.isDueToday) {
        await cancelWirdAlarms(wird.id);
        if (isSleepWird) {
          await PermissionManagerService.instance.cancelSleepReminder();
        }
        continue;
      }

      final resolvedTime = _resolveWirdTime(wird, prayerWindows);
      if (resolvedTime != null) {
        try {
          final hour = resolvedTime.hour;
          final minute = resolvedTime.minute;

          final cfg = customConfigs[wird.title] is Map ? Map<String, dynamic>.from(customConfigs[wird.title] as Map) : null;
          final blockSocialMedia = isSleepWird || wird.blockSocialMedia;
          final blockBeforeMinutes = wird.blockBeforeMinutes;
          final alertRingMode = wird.alertRingMode;
          final isMorningEveningAdhkar =
              wird.title.contains('أذكار الصباح') ||
              wird.title.contains('أذكار المساء');
          final alertSoundRaw =
              wird.alertSoundRaw ??
              (cfg?['alertSoundRaw'] as String?) ??
              (isMorningEveningAdhkar ? 'wird_dosari_sabbih' : 'tone_gentle');
          final ringOnSilent = wird.ringOnSilent;
          final boostVolume = wird.boostVolume;
          final customSoundPath = cfg?['customSoundPath'] as String?;

          int blockHour = hour;
          int blockMinute = minute;
          int durationMinutes = 45;

          if (isSleepWird) {
            final sleepHours = wird.targetUnits > 0 ? wird.targetUnits : 7;
            if (wird.preAlarmMinutes > 0) {
              var totalMin = hour * 60 + minute - wird.preAlarmMinutes;
              if (totalMin < 0) totalMin += 1440;
              blockHour = totalMin ~/ 60;
              blockMinute = totalMin % 60;
              durationMinutes = (sleepHours * 60) + wird.preAlarmMinutes;
            } else {
              durationMinutes = sleepHours * 60;
            }
          } else if (blockSocialMedia) {
            final baseDuration = wird.type == 'custom' && wird.targetUnits >= 5 ? wird.targetUnits : 45;
            var totalMin = hour * 60 + minute - blockBeforeMinutes;
            if (totalMin < 0) totalMin += 1440;
            blockHour = totalMin ~/ 60;
            blockMinute = totalMin % 60;
            durationMinutes = baseDuration + blockBeforeMinutes;
          }

          windows.add({
            'id': wird.id,
            'title': wird.title,
            'type': wird.type,
            'hour': blockHour,
            'minute': blockMinute,
            'durationMinutes': durationMinutes,
            'blockSocialMedia': blockSocialMedia,
            'alertRingMode': alertRingMode,
            'alertSoundRaw': alertSoundRaw,
            'sleepGuardMode': wird.sleepGuardMode,
            'sleepSnoozeMinutes': wird.sleepSnoozeMinutes,
            'isCompletedToday': wird.isCompletedToday,
          });

          // Cancel stale secondary slots (1..7) before rescheduling
          for (int slot = 1; slot <= 7; slot++) {
            await cancel(safeWirdNotificationId(wird.id, slot));
          }

          DateTime target = DateTime(now.year, now.month, now.day, hour, minute);
          if (wird.isCompletedToday) {
            // Cancel today's alarms and schedule tomorrow's occurrence so daily/sleep alarms stay alive
            await cancelWirdAlarms(wird.id);
            if (isSleepWird) {
              await PermissionManagerService.instance.cancelSleepReminder();
            }
            target = _addCalendarDay(target);
          } else if (target.isBefore(now)) {
            // Already passed today, schedule for next occurrence tomorrow (DST-safe)
            target = _addCalendarDay(target);
          }

          // 1. Exact Alarm at Wird Time
          if (isSleepWird && wird.sleepGuardMode == 'notify_then_block') {
            // Cancel standard slots 0 & 9 so switching from auto_block leaves no duplicate alarm
            await cancelWirdAlarms(wird.id);
            await PermissionManagerService.instance.scheduleSleepReminder(
              triggerTime: target,
              snoozeMinutes: wird.sleepSnoozeMinutes,
              title: wird.title,
            );
          } else {
            if (isSleepWird) {
              await PermissionManagerService.instance.cancelSleepReminder();
            }
            await scheduleWirdReminder(
              id: safeWirdNotificationId(wird.id, 0),
              title: isSleepWird ? 'حان موعد: ${wird.title}' : 'حان موعد: ${wird.title}',
              body: isSleepWird
                  ? 'حان موعد نومك المبارك.. أُغلقت تطبيقات المشتتات لترتاح وتستيقظ لصلاة الفجر بنشاط'
                  : 'استعن بالله وابدأ ${wird.title} الآن',
              targetTime: target,
            );
            if (!kIsWeb && Platform.isAndroid && alertRingMode != 'silent') {
              await PermissionManagerService.instance.scheduleWirdAudioAlarm(
                alarmId: safeWirdNotificationId(wird.id, 9),
                triggerTime: target,
                rawName: alertSoundRaw,
                wirdTitle: wird.title,
                wirdType: wird.type,
                customSoundPath: customSoundPath,
                ringOnSilent: ringOnSilent,
                boostVolume: boostVolume,
              );
            } else if (!kIsWeb && Platform.isAndroid) {
              await PermissionManagerService.instance.cancelWirdAudioAlarm(safeWirdNotificationId(wird.id, 9));
            }
          }

          // 2. Pre-alarm if configured
          if (wird.preAlarmMinutes > 0) {
            final preTime = target.subtract(Duration(minutes: wird.preAlarmMinutes));
            if (preTime.isAfter(now)) {
              await scheduleWirdReminder(
                id: safeWirdNotificationId(wird.id, 1),
                title: isSleepWird ? '🌙 اقترب موعد: ${wird.title}' : '⏳ اقترب موعد: ${wird.title}',
                body: isSleepWird
                    ? 'بقي ${wird.preAlarmMinutes} دقيقة على موعد نومك.. أُغلقت السوشيال ميديا لتهيئة نوم هادئ 🌿'
                    : 'بقي ${wird.preAlarmMinutes} دقيقة على موعد ${wird.title}',
                targetTime: preTime,
              );
            }
          }

          // 3. Persistent nagging reminders (+15m, +30m, +45m, +60m, +90m) until completed
          final sunnahCfg = await SunnahRemindersService.instance.load();
          if (!isSleepWird && sunnahCfg.wirdOverdueReminderEnabled) {
            const nagOffsets = [15, 30, 45, 60, 90];
            for (int i = 0; i < nagOffsets.length; i++) {
              final nagTime = target.add(Duration(minutes: nagOffsets[i]));
              if (nagTime.isAfter(now)) {
                await scheduleWirdReminder(
                  id: safeWirdNotificationId(wird.id, 2 + i),
                  title: 'تذكير: ${wird.title}',
                  body: 'لم يتم تسجيل إتمام ${wird.title} بعد.. أتممه الآن وأكد بالقسم.',
                  targetTime: nagTime,
                );
              }
            }
          }

          // 4. Automatic Suhoor reminder for Fasting Wirds
          final isFastingWird = wird.type.toLowerCase() == 'fasting' ||
              wird.title.contains('صيام') ||
              wird.title.contains('صوم');
          if (isFastingWird && sunnahCfg.suhoorEnabled) {
            final fajrWindow = prayerWindows.isNotEmpty ? prayerWindows.first : null;
            final fajrHour = (fajrWindow?['hour'] as num?)?.toInt() ?? 4;
            final fajrMinute = (fajrWindow?['minute'] as num?)?.toInt() ?? 45;
            var fajrDt = DateTime(now.year, now.month, now.day, fajrHour, fajrMinute);
            var suhoorDt = fajrDt.subtract(Duration(minutes: sunnahCfg.suhoorMinutesBeforeFajr));
            if (!suhoorDt.isAfter(now)) {
              suhoorDt = suhoorDt.add(const Duration(days: 1));
            }
            await scheduleWirdReminder(
              id: safeWirdNotificationId(wird.id, 7),
              title: '🌙 وقت السحور (${wird.title})',
              body: 'تسحروا فإن في السحور بركة • بقي ${sunnahCfg.suhoorMinutesBeforeFajr} دقيقة على أذان الفجر',
              targetTime: suhoorDt,
            );
          }
        } catch (_) {}
      } else if (wird.isCompletedToday) {
        await cancelWirdAlarms(wird.id);
      }
    }

    // Sync wird windows and social guard configuration to Native Android
    try {
      final prefs = await SharedPreferences.getInstance();
      final blockDuringWird = prefs.getBool('wird_block_social_during_wird') ?? true;
      final blockDuringPrayer = prefs.getBool('wird_block_social_during_prayer') ?? true;
      final intervalMinutes = (prefs.getInt('wird_social_reminder_interval_minutes') ?? 15).clamp(1, 40);

      final hasAnyBlockWird = windows.any((w) => w['blockSocialMedia'] == true);
      await PermissionManagerService.instance.updateSocialGuardConfig(
        blockDuringWird: blockDuringWird || hasAnyBlockWird,
        blockDuringPrayer: blockDuringPrayer,
        reminderIntervalMinutes: intervalMinutes,
        wirdWindows: windows,
        prayerWindows: prayerWindows,
      );
    } catch (_) {}
  }

  /// Trigger a test alarm in a few seconds (e.g. 10s) to verify background wakeup & sound
  Future<void> testAlarmInSeconds({
    int seconds = 10,
    String? rawName,
    String? wirdTitle,
    String? wirdType,
    String? customSoundPath,
  }) async {
    await init();

    if (!kIsWeb && Platform.isAndroid) {
      // Cancel any previous flutter_local_notifications test id to avoid sound collision
      try {
        await cancel(99999);
      } catch (_) {}

      // Trigger Native Android AlarmManager (Plays ONLY the selected sound with zero collision!)
      await PermissionManagerService.instance.scheduleNativeTestAlarm(
        seconds: seconds,
        rawName: rawName,
        wirdTitle: wirdTitle,
        wirdType: wirdType,
        customSoundPath: customSoundPath,
      );
      return;
    }

    // iOS fallback
    final target = DateTime.now().add(Duration(seconds: seconds));
    final tzTarget = tz.TZDateTime.from(target, tz.local);
    final safeTitle = (wirdTitle != null && wirdTitle.isNotEmpty) ? wirdTitle : 'الورد اليومي';
    try {
      await _notifications.zonedSchedule(
        id: 99999,
        title: '⏰ حان موعد: $safeTitle',
        body: 'استعن بالله وابدأ $safeTitle الآن ✨',
        scheduledDate: tzTarget,
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {}
  }

  /// Schedules an intelligent Post-Prayer Wird reminder (Iqama 15m + Prayer 20m = 35m post-azan)
  Future<void> schedulePostPrayerWird({
    required int id,
    required String prayerName,
    required String wirdTitle,
    required DateTime postPrayerTime,
  }) async {
    await init();
    if (postPrayerTime.isBefore(DateTime.now())) return;

    final tzTarget = tz.TZDateTime.from(postPrayerTime, tz.local);
    try {
      await _notifications.zonedSchedule(
        id: id,
        title: 'تقبل الله صلاتكم 🌿',
        body: 'انتهت صلاة $prayerName المباركة.. لا تبدأ في تصفح الهاتف قبل أن تظفر بـ: $wirdTitle ✨',
        scheduledDate: tzTarget,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            wirdChannelId,
            'تنبيهات الأوراد اليومية',
            importance: Importance.max,
            priority: Priority.max,
            color: Color(0xFF083B29),
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {}
  }

  Future<void> showImmediateNotification({
    required String title,
    required String body,
    int id = 999111,
  }) async {
    await init();
    try {
      await _notifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            wirdChannelId,
            'تنبيهات الأوراد اليومية',
            channelDescription: 'تنبيهات الأوراد المجدولة مع رنين واهتزاز',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBadge: true,
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }

  Future<void> cancelPrayerNotifications() async {
    for (final id in [101, 102, 103, 104, 105, 1101, 1102, 1103, 1104, 1105]) {
      await cancel(id);
    }
  }

  Future<void> cancelGeneralDhikrReminders() async {
    for (int id = 5000; id <= 5099; id++) {
      await cancel(id);
    }
  }

  Future<void> cancelSunnahAndTrackingReminders() async {
    for (int id = 6000; id <= 6099; id++) {
      await cancel(id);
    }
  }

  Future<void> cancelHadithTreasuresReminders() async {
    for (int id = 7000; id <= 7099; id++) {
      await cancel(id);
    }
  }

  /// Schedules time-bound (before sunrise / before sunset / before sleep) and rotating
  /// daily Hadith treasure notifications (IDs 7000-7099).
  Future<void> scheduleHadithTreasuresReminders(
    HadithTreasuresConfig config, {
    DateTime? fajrTime,
    DateTime? maghribTime,
  }) async {
    await init();
    await cancelHadithTreasuresReminders();
    if (kIsWeb) return;

    final now = DateTime.now();
    final fajrH = fajrTime?.hour ?? 4;
    final fajrM = fajrTime?.minute ?? 45;
    final maghribH = maghribTime?.hour ?? 18;
    final maghribM = maghribTime?.minute ?? 0;

    final selectedItems = config.selectedIds.isEmpty
        ? HadithTreasuresData.items
        : HadithTreasuresData.items
            .where((e) => config.selectedIds.contains(e.id))
            .toList();

    if (selectedItems.isEmpty) return;

    int nextId = 7000;
    final bool isIos = !kIsWeb && Platform.isIOS;
    int iosBudget = isIos ? await _iosAvailableNotificationSlots(maxForCategory: 8) : 100;

    Future<void> scheduleOne({
      required DateTime when,
      required String title,
      required String body,
    }) async {
      if (!when.isAfter(now) || nextId > 7099) return;
      if (isIos && iosBudget <= 0) return;
      final id = nextId++;
      if (isIos) iosBudget--;
      try {
        await _notifications.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(when, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              hadithTreasuresChannelId,
              'كنوز الحسنات وأحاديث الذكر',
              channelDescription: 'تذكيرات بأحاديث فضل الذكر قبل الشروق والغروب وحديث الحسنات اليومي',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
              playSound: true,
              enableVibration: true,
              color: Color(0xFF083B29),
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (_) {}
    }

    final hasSunriseSunset = selectedItems.any((e) => e.id == 'sunnah_100_sunrise_sunset');
    final hasSleepTasbih = selectedItems.any((e) => e.id == 'tasbih_fatimah_sleep');

    // 1. Time-bound Hadiths (next 7 days)
    for (int offset = 0; offset < 7 && nextId <= 7080; offset++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));

      if (config.sunriseSunsetEnabled && hasSunriseSunset) {
        final morningWhen = DateTime(day.year, day.month, day.day, fajrH, fajrM)
            .add(const Duration(minutes: 25));
        await scheduleOne(
          when: morningWhen,
          title: '🌅 كنز الحسنات قبل طلوع الشمس',
          body: 'سبحان الله ١٠٠، والحمد لله ١٠٠، والله أكبر ١٠٠، ولا إله إلا الله ١٠٠ • أفضل من مائة بدنة وفرس وعتق مائة رقبة',
        );

        final eveningWhen = DateTime(day.year, day.month, day.day, maghribH, maghribM)
            .subtract(const Duration(minutes: 30));
        await scheduleOne(
          when: eveningWhen,
          title: '🌇 كنز الحسنات قبل غروب الشمس',
          body: 'لا تفتك أذكار ما قبل الغروب (١٠٠×) لتنال أعظم الأجر قبل انقضاء اليوم',
        );
      }

      if (hasSleepTasbih) {
        await scheduleOne(
          when: DateTime(day.year, day.month, day.day, 21, 45),
          title: '✨ كنز قبل النوم (خير من خادم)',
          body: 'كبّر ٣٤ وسبّح ٣٣ واحمد ٣٣ عند أخذ مضجعك • متفق عليه',
        );
      }
    }

    // 2. Rotating daily Hadith treasure (next 14 days)
    if (config.dailyEnabled) {
      final dailyMin = _parseHhMm(config.dailyTime, fallback: 15 * 60 + 30);
      final dailyH = dailyMin ~/ 60;
      final dailyM = dailyMin % 60;

      for (int offset = 0; offset < 14 && nextId <= 7099; offset++) {
        final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
        final when = DateTime(day.year, day.month, day.day, dailyH, dailyM);
        final item = selectedItems[offset % selectedItems.length];
        await scheduleOne(
          when: when,
          title: '✨ ${item.title}',
          body: '${item.dhikrPhrase} • الفضل: ${item.rewardSummary}',
        );
      }
    }
  }

  /// Schedules Sunnah fasting (Mon/Thu, White Days 13-15, Arafah/Ashura), Suhoor,
  /// Friday Eve/Kahf/Response-hour, and daily Khatmah reminders (IDs 6000-6099).
  Future<void> scheduleSunnahAndTrackingReminders(
    SunnahRemindersConfig config, {
    DateTime? fajrTime,
    DateTime? maghribTime,
    int khatmahRemainingPages = 0,
  }) async {
    await init();
    await cancelSunnahAndTrackingReminders();
    if (kIsWeb) return;

    final now = DateTime.now();
    final eveningMin = _parseHhMm(config.eveningReminderTime, fallback: 21 * 60);
    final eveningHour = eveningMin ~/ 60;
    final eveningMinute = eveningMin % 60;

    final fajrH = fajrTime?.hour ?? 4;
    final fajrM = fajrTime?.minute ?? 45;
    final maghribH = maghribTime?.hour ?? 18;
    final maghribM = maghribTime?.minute ?? 0;

    int nextId = 6000;
    final Set<String> scheduledSuhoorDates = {};
    final bool isIos = !kIsWeb && Platform.isIOS;
    int iosBudget = isIos ? await _iosAvailableNotificationSlots(maxForCategory: 12) : 100;

    Future<void> scheduleOne({
      required DateTime when,
      required String title,
      required String body,
    }) async {
      if (!when.isAfter(now) || nextId > 6099) return;
      if (isIos && iosBudget <= 0) return;
      final id = nextId++;
      if (isIos) iosBudget--;
      try {
        await _notifications.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(when, tz.local),
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              sunnahRemindersChannelId,
              'تنبيهات السنن والصيام والختمة',
              channelDescription: 'تذكيرات صيام الاثنين والخميس والأيام البيض والسحور والختمة',
              importance: Importance.high,
              priority: Priority.high,
              playSound: true,
              enableVibration: true,
              color: const Color(0xFF083B29),
              icon: '@mipmap/ic_launcher',
              styleInformation: BigTextStyleInformation(
                body,
                contentTitle: title,
              ),
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (_) {}
    }

    Future<void> scheduleSuhoorForDay(DateTime fastDay, String reasonLabel) async {
      if (!config.suhoorEnabled) return;
      final key = '${fastDay.year}-${fastDay.month}-${fastDay.day}';
      if (scheduledSuhoorDates.contains(key)) return;
      scheduledSuhoorDates.add(key);

      final fajrOnDay = DateTime(fastDay.year, fastDay.month, fastDay.day, fajrH, fajrM);
      final suhoorTime = fajrOnDay.subtract(Duration(minutes: config.suhoorMinutesBeforeFajr));
      await scheduleOne(
        when: suhoorTime,
        title: '🌙 وقت السحور ($reasonLabel)',
        body: 'تسحروا فإن في السحور بركة • بقي ${config.suhoorMinutesBeforeFajr} دقيقة على الفجر',
      );
    }

    // Scan upcoming 30 days for Hijri + weekly Sunnahs
    for (int offset = 0; offset < 30 && nextId <= 6090; offset++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: offset));
      final tomorrow = day.add(const Duration(days: 1));
      final hijriTomorrow = HijriDateHelper.fromGregorian(tomorrow);
      final eveningWhen = DateTime(day.year, day.month, day.day, eveningHour, eveningMinute);

      // 1. Monday & Thursday fasting (Sunday & Wednesday evening + Suhoor)
      if (config.mondayThursdayEnabled &&
          (tomorrow.weekday == DateTime.monday || tomorrow.weekday == DateTime.thursday)) {
        final dayName = tomorrow.weekday == DateTime.monday ? 'الإثنين' : 'الخميس';
        await scheduleOne(
          when: eveningWhen,
          title: '🌙 غداً صيام $dayName',
          body: 'فضل الصيام: تُعرض الأعمال على الله في الإثنين والخميس فأحبّ أن يُعرض عملي وأنا صائم • لا تنسَ النية والسحور',
        );
        await scheduleSuhoorForDay(tomorrow, 'صيام $dayName');
      }

      // 2. White Days (13, 14, 15 Hijri)
      if (config.whiteDaysEnabled) {
        if (hijriTomorrow.day == 13) {
          await scheduleOne(
            when: eveningWhen,
            title: '✨ غداً تبدأ الأيام البيض (${hijriTomorrow.monthArabicName})',
            body: 'فضل الصيام: «صيام ثلاثة أيام من كل شهر صيام الدهر كله» • أيام ١٣ و١٤ و١٥ هجرياً، هيّئ نيتك والسحور',
          );
        }
        if (hijriTomorrow.isWhiteDay) {
          await scheduleSuhoorForDay(
            tomorrow,
            'الأيام البيض ${hijriTomorrow.day} ${hijriTomorrow.monthArabicName}',
          );
        }
      }

      // 3. Daily Nawafil (Duha & Witr) for the next 7 days
      if (offset < 7) {
        await scheduleOne(
          when: DateTime(day.year, day.month, day.day, 9, 0),
          title: '☀️ سنة صلاة الضحى (صلاة الأوابين)',
          body: 'فضلها: ركعتا الضحى تجزئان عن صدقة ٣٦٠ مفصلاً في بدنك',
        );
        await scheduleOne(
          when: DateTime(day.year, day.month, day.day, 22, 0),
          title: '🌙 سنة الوتر وقيام الليل',
          body: 'فضلها: «اجعلوا آخر صلاتكم بالليل وتراً» • اختم يومك بركعة أو ثلاث تناجِ بها ربك',
        );
      }

      // 3. Arafah & Ashura
      if (config.arafahAshuraEnabled) {
        if (hijriTomorrow.isArafah) {
          await scheduleOne(
            when: eveningWhen,
            title: '🕋 غداً يوم عرفة',
            body: 'صيام يوم عرفة يكفّر السنة الماضية والباقية.. لا تنسَ السحور',
          );
          await scheduleSuhoorForDay(tomorrow, 'يوم عرفة');
        } else if (hijriTomorrow.isAshura) {
          final label = hijriTomorrow.day == 9 ? 'تاسوعاء' : 'عاشوراء';
          await scheduleOne(
            when: eveningWhen,
            title: '🌙 غداً يوم $label',
            body: 'صيام عاشوراء يكفّر ذنوب سنة ماضية.. لا تنسَ النية والسحور',
          );
          await scheduleSuhoorForDay(tomorrow, 'يوم $label');
        }
      }

      // 4. Friday Eve (Thursday evening: "بكرة الجمعة")
      if (config.fridayEveEnabled && day.weekday == DateTime.thursday) {
        await scheduleOne(
          when: eveningWhen,
          title: '🌸 بكرة الجمعة.. أكثروا من الصلاة على النبي ﷺ',
          body: 'ليلة الجمعة المباركة قد بدأت • اللهم صلِّ وسلم على نبينا محمد ﷺ',
        );
      }

      // 5. Friday Kahf & Hour of Response
      if (config.kahfFridayEnabled && day.weekday == DateTime.friday) {
        await scheduleOne(
          when: DateTime(day.year, day.month, day.day, 9, 30),
          title: '📖 سورة الكهف • جمعة مباركة',
          body: 'من قرأ سورة الكهف في يوم الجمعة أضاء له من النور ما بين الجمعتين',
        );
        final maghribOnDay = DateTime(day.year, day.month, day.day, maghribH, maghribM);
        await scheduleOne(
          when: maghribOnDay.subtract(const Duration(minutes: 45)),
          title: '🤲 ساعة الاستجابة يوم الجمعة',
          body: 'اغتنم آخر ساعة قبل المغرب في الدعاء والصلاة على النبي ﷺ',
        );
      }
    }

    // 6. Khatmah daily reminder (today at 19:30 if remaining pages > 0)
    if (config.khatmahDailyReminderEnabled && khatmahRemainingPages > 0) {
      var khatmahWhen = DateTime(now.year, now.month, now.day, 19, 30);
      if (!khatmahWhen.isAfter(now)) {
        khatmahWhen = now.add(const Duration(hours: 2));
      }
      if (khatmahWhen.hour < 22) {
        await scheduleOne(
          when: khatmahWhen,
          title: '📖 تذكير ورد الختمة اليوم',
          body: 'باقي لك $khatmahRemainingPages صفحات لإتمام ورد ختمتك اليوم',
        );
      }
    }
  }

  static const int _iosMaxPendingNotifications = 50;

  Future<int> _iosAvailableNotificationSlots({required int maxForCategory}) async {
    if (kIsWeb || !Platform.isIOS) return maxForCategory;
    try {
      final pending = await _notifications.pendingNotificationRequests();
      final remaining = (_iosMaxPendingNotifications - pending.length).clamp(0, _iosMaxPendingNotifications);
      return remaining < maxForCategory ? remaining : maxForCategory;
    } catch (_) {
      return maxForCategory;
    }
  }

  bool _isInQuietHours(int minOfDay, int quietStartMin, int quietEndMin) {
    return quietStartMin > quietEndMin
        ? (minOfDay >= quietStartMin || minOfDay < quietEndMin)
        : (minOfDay >= quietStartMin && minOfDay < quietEndMin);
  }

  bool _isNearPrayerTime(DateTime candidate, List<DateTime>? upcomingPrayerTimes) {
    if (upcomingPrayerTimes == null || upcomingPrayerTimes.isEmpty) return false;
    final candMin = candidate.hour * 60 + candidate.minute;
    return upcomingPrayerTimes.any((pt) {
      final ptMin = pt.hour * 60 + pt.minute;
      final diff = (candMin - ptMin).abs();
      final circularDiff = diff < (1440 - diff) ? diff : (1440 - diff);
      return circularDiff < 10;
    });
  }

  /// Schedules periodic General Dhikr ("اذكر الله") and Friday Salawat reminders,
  /// respecting quiet hours (default 22:00 - 05:00) and avoiding collisions within 10 mins of prayer times.
  Future<void> scheduleGeneralDhikrReminders(
    GeneralDhikrConfig config, {
    List<DateTime>? upcomingPrayerTimes,
  }) async {
    await init();
    await cancelGeneralDhikrReminders();
    if (kIsWeb || (!config.enabled && !config.fridayEnabled)) return;

    final now = DateTime.now();
    final quietStartMin = _parseHhMm(config.quietStart, fallback: 22 * 60);
    final quietEndMin = _parseHhMm(config.quietEnd, fallback: 5 * 60);
    final bool isIos = !kIsWeb && Platform.isIOS;
    final int maxDhikrCount = isIos
        ? await _iosAvailableNotificationSlots(maxForCategory: 6)
        : 24;

    // 1. Optional periodic General Dhikr reminders (IDs 5000-5023)
    if (config.enabled && maxDhikrCount > 0) {
      final interval = Duration(minutes: config.intervalMinutes.clamp(5, 720));
      final playSound = config.soundId != 'silent';
      final isQuranSound = generalDhikrQuranSounds.containsKey(config.soundId);
      final dhikrChannelId = isQuranSound
          ? 'wird_general_dhikr_${config.soundId}_v1'
          : generalDhikrChannelId;
      final dhikrChannelName = isQuranSound
          ? generalDhikrQuranSounds[config.soundId]!
          : 'التذكير العام بالله والأذكار';
      DateTime candidate = now.add(interval);
      int scheduledCount = 0;

      for (int step = 0; step < 60 && scheduledCount < maxDhikrCount; step++) {
        final minOfDay = candidate.hour * 60 + candidate.minute;
        final inQuietHours = _isInQuietHours(minOfDay, quietStartMin, quietEndMin);
        final nearPrayer = _isNearPrayerTime(candidate, upcomingPrayerTimes);

        if (!inQuietHours && !nearPrayer) {
          final phrase = GeneralDhikrService.phraseForMode(config.phraseMode, scheduledCount);
          final tzDate = tz.TZDateTime.from(candidate, tz.local);
          try {
            await _notifications.zonedSchedule(
              id: 5000 + scheduledCount,
              title: 'اذكر الله 🌿',
              body: phrase,
              scheduledDate: tzDate,
              notificationDetails: NotificationDetails(
                android: AndroidNotificationDetails(
                  dhikrChannelId,
                  dhikrChannelName,
                  channelDescription: 'تذكيرات دورية هادئة بذكر الله طوال اليوم',
                  importance: Importance.defaultImportance,
                  priority: Priority.defaultPriority,
                  playSound: playSound,
                  sound: isQuranSound
                      ? RawResourceAndroidNotificationSound(config.soundId)
                      : null,
                  enableVibration: true,
                  color: const Color(0xFF083B29),
                  icon: '@mipmap/ic_launcher',
                ),
                iOS: DarwinNotificationDetails(
                  presentAlert: true,
                  presentSound: playSound,
                  sound: isQuranSound ? '${config.soundId}.mp3' : null,
                  presentBadge: false,
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            scheduledCount++;
          } catch (_) {}
        }
        candidate = candidate.add(interval);
      }
    }

    // 2. Default Friday & Thursday-night Salawat reminders (IDs 5050-5097)
    if (config.fridayEnabled) {
      final fridayInterval = Duration(minutes: config.fridayIntervalMinutes.clamp(15, 360));
      final thursdayStartMin = (upcomingPrayerTimes != null && upcomingPrayerTimes.length >= 4)
          ? (upcomingPrayerTimes[3].hour * 60 + upcomingPrayerTimes[3].minute)
          : 18 * 60;

      final fridayPlaySound = config.fridaySoundId != 'silent';
      final String fridayChannelId;
      final String fridayChannelName;
      final String? fridayRawSound;
      final String? fridayIosSound;
      if (config.fridaySoundId == 'dosari_salawat' || config.fridaySoundId == 'alafasy_salawat') {
        fridayChannelId = fridaySalawatDosariChannelId;
        fridayChannelName = 'تذكير يوم الجمعة (ياسر الدوسري)';
        fridayRawSound = 'quran_salawat_dosari';
        fridayIosSound = 'quran_salawat_dosari.mp3';
      } else if (config.fridaySoundId == 'minshawi_salawat') {
        fridayChannelId = fridaySalawatMinshawiChannelId;
        fridayChannelName = 'تذكير يوم الجمعة (المنشاوي)';
        fridayRawSound = 'quran_salawat_minshawi';
        fridayIosSound = 'quran_salawat_minshawi.mp3';
      } else if (config.fridaySoundId == 'silent') {
        fridayChannelId = generalDhikrChannelId;
        fridayChannelName = 'التذكير العام بالله والأذكار';
        fridayRawSound = null;
        fridayIosSound = null;
      } else {
        fridayChannelId = fridaySalawatYaaimsaleChannelId;
        fridayChannelName = 'تذكير يوم الجمعة (صلِّ على محمد)';
        fridayRawSound = 'sle_ai_mohmed';
        fridayIosSound = 'sle_ai_mohmed.m4a';
      }

      const fridayBodies = [
        'أكثروا من الصلاة على النبي ﷺ في ليلة الجمعة ويومها 🌸',
        '﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾ • اللهم صلِّ وسلم على نبينا محمد ﷺ',
        'جمعة مباركة • اللهم صلِّ وسلم وبارك على سيدنا محمد وعلى آله وصحبه أجمعين 🤍',
      ];

      final int maxFridayCount = isIos
          ? await _iosAvailableNotificationSlots(maxForCategory: 6)
          : 48;
      final limitDate = now.add(const Duration(days: 7));
      DateTime candidate = now.add(fridayInterval);
      int scheduledFridayCount = 0;

      while (candidate.isBefore(limitDate) && scheduledFridayCount < maxFridayCount) {
        final weekday = candidate.weekday;
        final isTargetDay = weekday == DateTime.friday ||
            (config.fridayIncludeThursdayNight && weekday == DateTime.thursday);

        if (!isTargetDay) {
          // Jump to start of next day to avoid unnecessary iterations
          candidate = DateTime(candidate.year, candidate.month, candidate.day + 1, 0, 0);
          continue;
        }

        final minOfDay = candidate.hour * 60 + candidate.minute;
        final inQuietHours = _isInQuietHours(minOfDay, quietStartMin, quietEndMin);
        final inThursdayWindow = weekday != DateTime.thursday || minOfDay >= thursdayStartMin;
        final nearPrayer = _isNearPrayerTime(candidate, upcomingPrayerTimes);

        if (inThursdayWindow && !inQuietHours && !nearPrayer) {
          final tzDate = tz.TZDateTime.from(candidate, tz.local);
          try {
            await _notifications.zonedSchedule(
              id: 5050 + scheduledFridayCount,
              title: 'صلِّ على النبي ﷺ 🌸',
              body: fridayBodies[scheduledFridayCount % fridayBodies.length],
              scheduledDate: tzDate,
              notificationDetails: NotificationDetails(
                android: AndroidNotificationDetails(
                  fridayChannelId,
                  fridayChannelName,
                  channelDescription: 'تذكير دوري بالصلاة على النبي ﷺ ليلة ويوم الجمعة',
                  importance: Importance.high,
                  priority: Priority.high,
                  playSound: fridayPlaySound,
                  sound: fridayRawSound != null
                      ? RawResourceAndroidNotificationSound(fridayRawSound)
                      : null,
                  enableVibration: true,
                  color: const Color(0xFF083B29),
                  icon: '@mipmap/ic_launcher',
                ),
                iOS: DarwinNotificationDetails(
                  presentAlert: true,
                  presentSound: fridayPlaySound,
                  sound: fridayIosSound,
                  presentBadge: false,
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            scheduledFridayCount++;
          } catch (_) {}
        }

        candidate = candidate.add(fridayInterval);
      }
    }
  }

  int _parseHhMm(String value, {required int fallback}) {
    final parts = value.split(':');
    if (parts.length != 2) return fallback;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return fallback;
    return (h.clamp(0, 23) * 60) + m.clamp(0, 59);
  }

  Future<void> cancel(int id) async {
    await _notifications.cancel(id: id);
  }

  /// Safe 32-bit integer Notification ID generator to prevent integer overflow crashes
  static int safeWirdNotificationId(int rawId, int slot) {
    final normalized = (rawId.abs() % 100000000) * 10 + (slot % 10);
    return 10000 + normalized;
  }

  /// Cancels all scheduled reminder alarms for a specific wird safely (slots 0..9, including Slot 7 Suhoor)
  Future<void> cancelWirdAlarms(int rawId) async {
    for (int slot = 0; slot <= 9; slot++) {
      await cancel(safeWirdNotificationId(rawId, slot));
    }
    if (!kIsWeb && Platform.isAndroid) {
      await PermissionManagerService.instance.cancelWirdAudioAlarm(safeWirdNotificationId(rawId, 9));
    }
  }

  static void _executeAudioAction(String actionId) {
    switch (actionId) {
      case 'action_toggle_play':
        AdhkarAudioController.instance.togglePlayPause();
        break;
      case 'action_rewind_10':
        AdhkarAudioController.instance.seekBy(-10);
        break;
      case 'action_forward_10':
        AdhkarAudioController.instance.seekBy(10);
        break;
      case 'action_stop':
        AdhkarAudioController.instance.stop();
        break;
    }
  }

  /// Displays or updates the native Android media notification in the quick settings / notification shade.
  Future<void> updateAdhkarAudioNotification({
    required String title,
    required String reciterName,
    required bool isPlaying,
  }) async {
    if (kIsWeb) return;

    final androidDetails = AndroidNotificationDetails(
      adhkarAudioChannelId,
      'مشغل صوتيات الأذكار',
      channelDescription: 'التحكم في تشغيل أذكار الصباح والمساء من شريط الإشعارات',
      importance: Importance.low,
      priority: Priority.low,
      color: const Color(0xFF083B29),
      icon: '@mipmap/ic_launcher',
      ongoing: isPlaying,
      autoCancel: false,
      showWhen: false,
      enableVibration: false,
      playSound: false,
      styleInformation: const MediaStyleInformation(),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'action_rewind_10',
          '⏪ 10ث',
          showsUserInterface: false,
          cancelNotification: false,
        ),
        AndroidNotificationAction(
          'action_toggle_play',
          isPlaying ? '⏸️ إيقاف' : '▶️ تشغيل',
          showsUserInterface: false,
          cancelNotification: false,
        ),
        const AndroidNotificationAction(
          'action_forward_10',
          '⏩ 10ث',
          showsUserInterface: false,
          cancelNotification: false,
        ),
        const AndroidNotificationAction(
          'action_stop',
          '⏹️ إغلاق',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentBadge: false,
    );

    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _notifications.show(
      id: adhkarAudioNotificationId,
      title: title,
      body: '$reciterName • ${isPlaying ? "يعمل الآن 🔊" : "متوقف مؤقتاً ⏸️"}',
      notificationDetails: details,
    );
  }

  /// Cancels the media player notification when audio is stopped.
  Future<void> cancelAdhkarAudioNotification() async {
    if (kIsWeb) return;
    try {
      await _notifications.cancel(id: adhkarAudioNotificationId);
    } catch (_) {}
  }
}
