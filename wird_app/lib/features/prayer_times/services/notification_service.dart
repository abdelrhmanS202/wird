import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/general_dhikr_service.dart';
import '../../../core/services/permission_manager_service.dart';
import '../../adhkar/presentation/controllers/adhkar_audio_controller.dart';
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
  static const String protectionAlertChannelId = 'wird_protection_alert_channel';
  static const String adhkarAudioChannelId = 'wird_adhkar_media_channel';
  static const int adhkarAudioNotificationId = 8888;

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
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.requestExactAlarmsPermission();

      // Delete legacy channel if existed
      try {
        await androidPlugin?.deleteNotificationChannel(channelId: 'wird_azan_channel');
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

    if (!kIsWeb && Platform.isAndroid) {
      final prefs = await SharedPreferences.getInstance();
      final service = prayerService ?? PrayerTimesService(prefs: prefs);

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

        // Roll forward to tomorrow if today's prayer time has already passed
        if (!prayerTime.isAfter(now)) {
          prayerTime = prayerTime.add(const Duration(days: 1));
        }

        if (enablePreAlert) {
          var preAlertTime = prayerTime.subtract(Duration(minutes: preAlertMinutes));
          if (!preAlertTime.isAfter(now)) {
            preAlertTime = preAlertTime.add(const Duration(days: 1));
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

        if (enableAzan) {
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
        final prayerName = p['name'] as String;
        var prayerTime = p['time'] as DateTime;
        if (!prayerTime.isAfter(now)) {
          prayerTime = prayerTime.add(const Duration(days: 1));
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
        if (enableAzan) {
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
          final alertSoundRaw = wird.alertSoundRaw ?? (cfg?['alertSoundRaw'] as String?) ?? 'tone_gentle';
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

          // If completed today, cancel alarms for today
          if (wird.isCompletedToday) {
            await cancelWirdAlarms(wird.id);
            if (isSleepWird) {
              await PermissionManagerService.instance.cancelSleepReminder();
            }
            continue;
          }

          DateTime target = DateTime(now.year, now.month, now.day, hour, minute);
          if (target.isBefore(now)) {
            // Already passed today, schedule for next occurrence tomorrow
            target = target.add(const Duration(days: 1));
          }

          // 1. Exact Alarm at Wird Time
          if (isSleepWird && wird.sleepGuardMode == 'notify_then_block') {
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
          if (!isSleepWird) {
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
    for (int id = 5000; id <= 5047; id++) {
      await cancel(id);
    }
  }

  /// Schedules periodic General Dhikr ("اذكر الله") reminders on their own channel
  /// (IDs 5000-5047), respecting quiet hours and avoiding collisions within 10 mins of prayer times.
  Future<void> scheduleGeneralDhikrReminders(
    GeneralDhikrConfig config, {
    List<DateTime>? upcomingPrayerTimes,
  }) async {
    await init();
    await cancelGeneralDhikrReminders();
    if (!config.enabled || kIsWeb) return;

    final now = DateTime.now();
    final interval = Duration(minutes: config.intervalMinutes.clamp(5, 720));
    final quietStartMin = _parseHhMm(config.quietStart, fallback: 23 * 60);
    final quietEndMin = _parseHhMm(config.quietEnd, fallback: 5 * 60);
    final playSound = config.soundId != 'silent';

    DateTime candidate = now.add(interval);
    int scheduledCount = 0;

    for (int step = 0; step < 60 && scheduledCount < 24; step++) {
      final minOfDay = candidate.hour * 60 + candidate.minute;
      final inQuietHours = quietStartMin > quietEndMin
          ? (minOfDay >= quietStartMin || minOfDay < quietEndMin)
          : (minOfDay >= quietStartMin && minOfDay < quietEndMin);

      final nearPrayer = upcomingPrayerTimes?.any(
            (pt) => pt.difference(candidate).inMinutes.abs() < 10,
          ) ??
          false;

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
                generalDhikrChannelId,
                'التذكير العام بالله والأذكار',
                channelDescription: 'تذكيرات دورية هادئة بذكر الله طوال اليوم',
                importance: Importance.defaultImportance,
                priority: Priority.defaultPriority,
                playSound: playSound,
                enableVibration: true,
                color: const Color(0xFF083B29),
                icon: '@mipmap/ic_launcher',
              ),
              iOS: DarwinNotificationDetails(
                presentAlert: true,
                presentSound: playSound,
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

  /// Cancels all scheduled reminder alarms for a specific wird safely
  Future<void> cancelWirdAlarms(int rawId) async {
    for (int slot = 0; slot <= 6; slot++) {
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
