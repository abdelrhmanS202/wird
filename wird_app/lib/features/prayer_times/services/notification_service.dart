import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/permission_manager_service.dart';
import '../../wird_manager/domain/entities/wird_entity.dart';
import '../data/models/prayer_times_model.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  factory NotificationService() => instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  static const String azanChannelId = 'wird_azan_channel';
  static const String prePrayerChannelId = 'wird_pre_prayer_channel';
  static const String wirdChannelId = 'wird_routine_channel';

  Future<void> init() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      _isInitialized = true;
      return;
    }

    tz.initializeTimeZones();
    try {
      final prefs = await SharedPreferences.getInstance();
      final userTz = prefs.getString('USER_TIMEZONE') ?? 'Africa/Cairo';
      if (tz.timeZoneDatabase.locations.containsKey(userTz)) {
        tz.setLocalLocation(tz.getLocation(userTz));
      } else {
        final now = DateTime.now();
        for (final loc in tz.timeZoneDatabase.locations.values) {
          if (loc.currentTimeZone.offset == now.timeZoneOffset) {
            tz.setLocalLocation(loc);
            break;
          }
        }
      }
    } catch (_) {}

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _notifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification click if needed
      },
    );

    if (!kIsWeb && Platform.isAndroid) {
      final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();

      // Create high-importance Android Channels
      const azanChannel = AndroidNotificationChannel(
        azanChannelId,
        'أذان الصلوات المفروضة',
        description: 'إشعارات الأذان ودخول أوقات الصلاة بصوت الأذان',
        importance: Importance.max,
        playSound: true,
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

      await androidPlugin?.createNotificationChannel(azanChannel);
      await androidPlugin?.createNotificationChannel(prePrayerChannel);
      await androidPlugin?.createNotificationChannel(wirdChannel);
    }

    _isInitialized = true;
  }

  /// Schedules both the Azan alert and the 15-minute Pre-Prayer alert for all 5 daily prayers
  Future<void> scheduleDailyPrayers({
    required PrayerTimesModel timings,
    bool enableAzan = true,
    bool enablePreAlert = true,
    int preAlertMinutes = 15,
  }) async {
    await init();

    final prayers = [
      {'id': 101, 'name': 'الفجر', 'time': timings.getPrayerDateTime('fajr')},
      {'id': 102, 'name': 'الظهر', 'time': timings.getPrayerDateTime('dhuhr')},
      {'id': 103, 'name': 'العصر', 'time': timings.getPrayerDateTime('asr')},
      {'id': 104, 'name': 'المغرب', 'time': timings.getPrayerDateTime('maghrib')},
      {'id': 105, 'name': 'العشاء', 'time': timings.getPrayerDateTime('isha')},
    ];

    final now = DateTime.now();

    for (final p in prayers) {
      final prayerId = p['id'] as int;
      final prayerName = p['name'] as String;
      final prayerTime = p['time'] as DateTime;

      // 1. Pre-Prayer Reminder (15 minutes before)
      if (enablePreAlert) {
        final preAlertTime = prayerTime.subtract(Duration(minutes: preAlertMinutes));
        if (preAlertTime.isAfter(now)) {
          final tzPreAlertTime = tz.TZDateTime.from(preAlertTime, tz.local);
          try {
            await _notifications.zonedSchedule(
              id: prayerId + 1000,
              title: 'اقتربت صلاة $prayerName',
              body: 'بقي $preAlertMinutes دقيقة على أذان $prayerName.. تأهب بالوضوء والاستعداد',
              scheduledDate: tzPreAlertTime,
              notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                  prePrayerChannelId,
                  'تنبيه الاستعداد للصلاة',
                  importance: Importance.high,
                  priority: Priority.high,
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
      }

      // 2. Exact Prayer Azan Alert
      if (enableAzan) {
        if (prayerTime.isAfter(now)) {
          final tzPrayerTime = tz.TZDateTime.from(prayerTime, tz.local);
          try {
            await _notifications.zonedSchedule(
              id: prayerId,
              title: 'حان الآن أذان صلاة $prayerName',
              body: 'حي على الصلاة.. حي على الفلاح • أذان $prayerName حسب توقيت ${timings.city}',
              scheduledDate: tzPrayerTime,
              notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                  azanChannelId,
                  'أذان الصلوات المفروضة',
                  importance: Importance.max,
                  priority: Priority.max,
                  fullScreenIntent: true,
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

  /// Automatically schedules ringing alarms and overdue reminders for all active wirds
  Future<void> scheduleWirds(List<WirdEntity> wirds) async {
    await init();
    final now = DateTime.now();

    final List<Map<String, dynamic>> windows = [];

    for (final wird in wirds) {
      if (wird.scheduleType == 'fixed_time' && wird.fixedTime != null && wird.fixedTime!.contains(':')) {
        try {
          final parts = wird.fixedTime!.split(':');
          final hour = int.parse(parts[0].trim());
          final minute = int.parse(parts[1].trim());

          final isSleepWird = wird.type == 'sleep';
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
          }

          windows.add({
            'id': wird.id,
            'title': wird.title,
            'type': wird.type,
            'hour': blockHour,
            'minute': blockMinute,
            'durationMinutes': durationMinutes,
            'isCompletedToday': wird.isCompletedToday,
          });

          // If completed today, cancel alarms for today
          if (wird.isCompletedToday) {
            await cancelWirdAlarms(wird.id);
            continue;
          }

          DateTime target = DateTime(now.year, now.month, now.day, hour, minute);
          if (target.isBefore(now)) {
            // Already passed today, schedule for next occurrence tomorrow
            target = target.add(const Duration(days: 1));
          }

          // 1. Exact Alarm at Wird Time (Heads-up alert with high priority and sound)
          await scheduleWirdReminder(
            id: safeWirdNotificationId(wird.id, 0),
            title: isSleepWird ? 'موعد النوم الصحي والسكينة 🌙' : 'موعد وردك اليومي 🌿',
            body: isSleepWird
                ? 'حان موعد نومك المبارك.. أُغلقت تطبيقات المشتتات لترتاح وتستيقظ لصلاة الفجر بنشاط 🤲'
                : 'حان موعد: ${wird.title} • بارك الله في أوقاتك وأعانك على ذكره ✨',
            targetTime: target,
          );

          // 2. Pre-alarm if configured
          if (wird.preAlarmMinutes > 0) {
            final preTime = target.subtract(Duration(minutes: wird.preAlarmMinutes));
            if (preTime.isAfter(now)) {
              await scheduleWirdReminder(
                id: safeWirdNotificationId(wird.id, 1),
                title: isSleepWird ? 'الاستعداد للنوم وإغلاق المشتتات 🌙' : 'اقترب موعد الورد ⏳',
                body: isSleepWird
                    ? 'بقي ${wird.preAlarmMinutes} دقيقة على موعد نومك.. أُغلقت السوشيال ميديا لتهيئة نوم هادئ 🌿'
                    : 'بقي ${wird.preAlarmMinutes} دقيقة على موعد: ${wird.title}',
                targetTime: preTime,
              );
            }
          }

          // 3. Overdue reminder (1 hour after wird time if user delayed)
          if (!isSleepWird) {
            final overdueTime = target.add(const Duration(minutes: 60));
            if (overdueTime.isAfter(now)) {
              await scheduleWirdReminder(
                id: safeWirdNotificationId(wird.id, 2),
                title: 'تذكير بورد متأخر 🌿',
                body: 'مرت ساعة على موعد: ${wird.title}.. خذ دقائق لربك وسيرتاح قلبك 🤲',
                targetTime: overdueTime,
              );
            }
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

      List<Map<String, dynamic>> prayerWindows = [];
      final cachedPrayersStr = prefs.getString('cached_prayer_windows_json');
      if (cachedPrayersStr != null) {
        try {
          prayerWindows = (jsonDecode(cachedPrayersStr) as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        } catch (_) {}
      }

      await PermissionManagerService.instance.updateSocialGuardConfig(
        blockDuringWird: blockDuringWird,
        blockDuringPrayer: blockDuringPrayer,
        reminderIntervalMinutes: intervalMinutes,
        wirdWindows: windows,
        prayerWindows: prayerWindows,
      );
    } catch (_) {}
  }

  /// Trigger a test alarm in a few seconds (e.g. 10s) to verify background wakeup & sound
  Future<void> testAlarmInSeconds({int seconds = 10, String? rawName}) async {
    await init();

    if (!kIsWeb && Platform.isAndroid) {
      // Cancel any previous flutter_local_notifications test id to avoid sound collision
      try {
        await cancel(99999);
      } catch (_) {}

      // Trigger Native Android AlarmManager (Plays ONLY the selected sound with zero collision!)
      await PermissionManagerService.instance.scheduleNativeTestAlarm(seconds: seconds, rawName: rawName);
      return;
    }

    // iOS fallback
    final target = DateTime.now().add(Duration(seconds: seconds));
    final tzTarget = tz.TZDateTime.from(target, tz.local);
    try {
      await _notifications.zonedSchedule(
        id: 99999,
        title: '🔔 حان الآن موعد الورد اليومي المبارك',
        body: 'ما شاء الله! رنين المنبه يعمل بنجاح في الخلفية على هاتفك ورنين الصوت والاهتزاز مفعل ✨',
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

  Future<void> cancel(int id) async {
    await _notifications.cancel(id: id);
  }

  /// Safe 32-bit integer Notification ID generator to prevent integer overflow crashes
  static int safeWirdNotificationId(int rawId, int slot) {
    final normalized = (rawId.abs() % 100000000) * 10 + (slot % 10);
    return 10000 + normalized;
  }

  /// Cancels all scheduled reminder alarms for a specific wird safely
  Future<void> cancelWirdAlarms(int rawId) async {
    await cancel(safeWirdNotificationId(rawId, 0));
    await cancel(safeWirdNotificationId(rawId, 1));
    await cancel(safeWirdNotificationId(rawId, 2));
  }
}
