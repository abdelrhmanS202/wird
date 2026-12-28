import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ringtone_service.dart';

class PermissionStatusModel {
  final bool locationGranted;
  final bool notificationsGranted;
  final bool exactAlarmsGranted;
  final bool usageStatsGranted;
  final bool overlayGranted;
  final bool batteryOptimizationIgnored;
  final bool isSocialGuardRunning;

  const PermissionStatusModel({
    required this.locationGranted,
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
    required this.usageStatsGranted,
    required this.overlayGranted,
    required this.batteryOptimizationIgnored,
    this.isSocialGuardRunning = false,
  });

  bool get isEssentialGranted => locationGranted && notificationsGranted;
}

class PermissionManagerService {
  static final PermissionManagerService instance = PermissionManagerService._internal();
  factory PermissionManagerService() => instance;
  PermissionManagerService._internal();

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  static const MethodChannel _channel = MethodChannel('com.wird.app/system_permissions');
  static const String _keyFirstLaunchCompleted = 'wird_permissions_first_launch_done';

  Future<bool> isFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_keyFirstLaunchCompleted) ?? false);
  }

  Future<void> markFirstLaunchCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyFirstLaunchCompleted, true);
  }

  Future<PermissionStatusModel> checkAllPermissions() async {
    // 1. Location
    bool locationGranted = false;
    try {
      final locStatus = await Geolocator.checkPermission();
      locationGranted = locStatus == LocationPermission.always || locStatus == LocationPermission.whileInUse;
    } catch (_) {}

    // 2. Notifications & Exact Alarms (read-only check; never trigger system prompts here)
    bool notifsGranted = false;
    bool exactAlarmGranted = true;
    if (_isAndroid) {
      final notifPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      notifsGranted = await notifPlugin?.areNotificationsEnabled() ?? false;
      exactAlarmGranted = await notifPlugin?.canScheduleExactNotifications() ?? false;
    } else if (!kIsWeb && Platform.isIOS) {
      final iosPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final perms = await iosPlugin?.checkPermissions();
      notifsGranted = perms?.isEnabled ?? false;
    }

    // 3. Android System Permissions via MethodChannel
    bool usageStats = false;
    bool overlay = false;
    bool batteryOpt = false;
    bool guardRunning = false;

    if (_isAndroid) {
      try {
        final res = await _channel.invokeMethod<Map>('checkPermissions');
        if (res != null) {
          usageStats = res['usageStats'] == true;
          overlay = res['overlay'] == true;
          batteryOpt = res['batteryOptimization'] == true;
          guardRunning = res['socialGuardRunning'] == true;
        }
      } catch (_) {}
    }

    return PermissionStatusModel(
      locationGranted: locationGranted,
      notificationsGranted: notifsGranted,
      exactAlarmsGranted: exactAlarmGranted,
      usageStatsGranted: usageStats,
      overlayGranted: overlay,
      batteryOptimizationIgnored: batteryOpt,
      isSocialGuardRunning: guardRunning,
    );
  }

  // 1. Request Location
  Future<bool> requestLocationPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  // 2. Request Notifications & Alarms
  Future<bool> requestNotificationPermission() async {
    if (_isAndroid) {
      final notifPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final granted = await notifPlugin?.requestNotificationsPermission() ?? false;
      final canExact = await notifPlugin?.canScheduleExactNotifications() ?? false;
      if (!canExact) {
        await notifPlugin?.requestExactAlarmsPermission();
      }
      return granted;
    }
    if (!kIsWeb && Platform.isIOS) {
      final iosPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await iosPlugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  // 3. Request Usage Stats (للسوشيال ميديا وحارس الوقت)
  Future<void> requestUsageStatsPermission() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('requestUsageStats');
    } catch (_) {}
  }

  // 4. Request Draw Over Other Apps (الظهور فوق التطبيقات)
  Future<void> requestOverlayPermission() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('requestOverlay');
    } catch (_) {}
  }

  // 5. Request Battery Optimization Exemption (إيقاف موفر البطارية للمنبه)
  Future<void> requestBatteryOptimizationPermission() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('requestBatteryOptimization');
    } catch (_) {}
  }

  // 6. Social Media Guard Service Control
  Future<bool> startSocialGuard() async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('startSocialGuard');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopSocialGuard() async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('stopSocialGuard');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isSocialGuardRunning() async {
    if (!_isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('isSocialGuardRunning');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Triggers a test mindful reminder immediately (Heads-up notification + floating overlay)
  Future<void> testSocialReminderMessage() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('testSocialReminder');
    } catch (_) {}
  }

  /// Schedules native Android AlarmManager wakeup with loud ringtone & vibration
  Future<void> scheduleNativeTestAlarm({
    int seconds = 10,
    String? rawName,
    String? wirdTitle,
    String? wirdType,
    String? customSoundPath,
  }) async {
    if (!_isAndroid) return;
    try {
      final ringtone = await RingtoneService.instance.getSelectedRingtone();
      final sound = rawName ?? ringtone.rawName;
      await _channel.invokeMethod('scheduleNativeTestAlarm', {
        'seconds': seconds,
        'rawName': sound,
        'wirdTitle': ?wirdTitle,
        'wirdType': ?wirdType,
        'customSoundPath': ?customSoundPath,
      });
    } catch (_) {}
  }

  Future<void> saveWirdCustomSoundPath(String? path) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('saveWirdCustomSoundPath', {'path': path ?? ''});
    } catch (_) {}
  }

  Future<void> stopAlarm() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('stopAlarm');
    } catch (_) {}
  }

  Future<void> schedulePrayerAlarms({
    required List<Map<String, dynamic>> alarms,
    required String azanSoundPath,
    required String azanFallbackRaw,
    required String azanSoundMode,
    String fajrAzanSoundPath = '',
    String fajrAzanFallbackRaw = 'azan',
    String fajrAzanSoundMode = 'audio',
    required String preSoundPath,
    required String preFallbackRaw,
    required String preSoundMode,
    String fajrPreSoundPath = '',
    String fajrPreFallbackRaw = 'fagr',
    String fajrPreSoundMode = 'audio',
    required bool ringOnSilent,
    required bool flipToSilence,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('schedulePrayerAlarms', {
        'alarms': alarms,
        'azanSoundPath': azanSoundPath,
        'azanFallbackRaw': azanFallbackRaw,
        'azanSoundMode': azanSoundMode,
        'fajrAzanSoundPath': fajrAzanSoundPath,
        'fajrAzanFallbackRaw': fajrAzanFallbackRaw,
        'fajrAzanSoundMode': fajrAzanSoundMode,
        'preSoundPath': preSoundPath,
        'preFallbackRaw': preFallbackRaw,
        'preSoundMode': preSoundMode,
        'fajrPreSoundPath': fajrPreSoundPath,
        'fajrPreFallbackRaw': fajrPreFallbackRaw,
        'fajrPreSoundMode': fajrPreSoundMode,
        'ringOnSilent': ringOnSilent,
        'flipToSilence': flipToSilence,
      });
    } catch (_) {}
  }

  Future<void> updatePrayerSoundConfig({
    required String azanSoundPath,
    required String azanFallbackRaw,
    required String azanSoundMode,
    String fajrAzanSoundPath = '',
    String fajrAzanFallbackRaw = 'azan',
    String fajrAzanSoundMode = 'audio',
    required String preSoundPath,
    required String preFallbackRaw,
    required String preSoundMode,
    String fajrPreSoundPath = '',
    String fajrPreFallbackRaw = 'fagr',
    String fajrPreSoundMode = 'audio',
    required bool ringOnSilent,
    required bool flipToSilence,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('updatePrayerSoundConfig', {
        'azanSoundPath': azanSoundPath,
        'azanFallbackRaw': azanFallbackRaw,
        'azanSoundMode': azanSoundMode,
        'fajrAzanSoundPath': fajrAzanSoundPath,
        'fajrAzanFallbackRaw': fajrAzanFallbackRaw,
        'fajrAzanSoundMode': fajrAzanSoundMode,
        'preSoundPath': preSoundPath,
        'preFallbackRaw': preFallbackRaw,
        'preSoundMode': preSoundMode,
        'fajrPreSoundPath': fajrPreSoundPath,
        'fajrPreFallbackRaw': fajrPreFallbackRaw,
        'fajrPreSoundMode': fajrPreSoundMode,
        'ringOnSilent': ringOnSilent,
        'flipToSilence': flipToSilence,
      });
    } catch (_) {}
  }

  Future<void> cancelAllPrayerAlarms() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('cancelAllPrayerAlarms');
    } catch (_) {}
  }

  Future<void> stopPrayerAudio() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('stopPrayerAudio');
    } catch (_) {}
  }

  Future<void> testPrayerAudio({
    required bool isPreAlert,
    required String soundPath,
    required String fallbackRaw,
    required String soundMode,
    required bool ringOnSilent,
    required bool flipToSilence,
    String? prayerKey,
    String? prayerName,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('testPrayerAudio', {
        'isPreAlert': isPreAlert,
        'soundPath': soundPath,
        'fallbackRaw': fallbackRaw,
        'soundMode': soundMode,
        'ringOnSilent': ringOnSilent,
        'flipToSilence': flipToSilence,
        'prayerKey': ?prayerKey,
        'prayerName': ?prayerName,
      });
    } catch (_) {}
  }

  Future<Map<String, String>?> pickCustomAudioFile(String slot) async {
    if (!_isAndroid) return null;
    try {
      final res = await _channel.invokeMethod<Map>('pickCustomAudioFile', {'slot': slot});
      if (res == null) return null;
      final path = res['path']?.toString();
      final name = res['name']?.toString();
      if (path == null || path.isEmpty) return null;
      return {'path': path, 'name': name ?? 'صوت مخصص'};
    } catch (_) {
      return null;
    }
  }

  /// Automatically starts the social guard if usage access is permitted
  Future<void> autoStartGuardIfPermitted() async {
    if (!_isAndroid) return;
    try {
      final status = await checkAllPermissions();
      if (status.usageStatsGranted && !status.isSocialGuardRunning) {
        await startSocialGuard();
      }
    } catch (_) {}
  }

  /// Updates social guard configuration in native Android:
  /// - blockDuringWird: hard block social media if a wird is active now
  /// - blockDuringPrayer: hard block social media if a prayer is active now
  /// - reminderIntervalMinutes: reminder cooldown outside wird/prayer time (1..40 minutes)
  /// - wirdWindows: list of today's scheduled wirds with times
  /// - prayerWindows: list of today's prayer times
  Future<void> updateSocialGuardConfig({
    required bool blockDuringWird,
    bool blockDuringPrayer = true,
    required int reminderIntervalMinutes,
    List<Map<String, dynamic>>? wirdWindows,
    List<Map<String, dynamic>>? prayerWindows,
  }) async {
    if (!_isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();

      // If prayerWindows not provided, restore from cached prayer windows to avoid wiping
      List<Map<String, dynamic>>? effectivePrayers = prayerWindows;
      if (effectivePrayers == null || effectivePrayers.isEmpty) {
        final cached = prefs.getString('cached_prayer_windows_json');
        if (cached != null) {
          try {
            effectivePrayers = (jsonDecode(cached) as List)
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
          } catch (_) {}
        }
      }

      await _channel.invokeMethod('updateSocialGuardConfig', {
        'blockDuringWird': blockDuringWird,
        'blockDuringPrayer': blockDuringPrayer,
        'reminderIntervalMinutes': reminderIntervalMinutes.clamp(1, 40),
        'wirdWindows': ?wirdWindows,
        if (effectivePrayers != null && effectivePrayers.isNotEmpty) 'prayerWindows': effectivePrayers,
      });
    } catch (_) {}
  }

  Future<void> scheduleWirdAudioAlarm({
    required int alarmId,
    required DateTime triggerTime,
    String? rawName,
    String? wirdTitle,
    String? wirdType,
    String? customSoundPath,
    bool ringOnSilent = false,
    bool boostVolume = false,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('scheduleWirdAudioAlarm', {
        'alarmId': alarmId,
        'triggerAtMillis': triggerTime.millisecondsSinceEpoch,
        'rawName': rawName,
        'wirdTitle': wirdTitle,
        'wirdType': wirdType,
        'customSoundPath': customSoundPath,
        'ringOnSilent': ringOnSilent,
        'boostVolume': boostVolume,
      });
    } catch (_) {}
  }

  Future<void> cancelWirdAudioAlarm(int alarmId) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('cancelWirdAudioAlarm', {
        'alarmId': alarmId,
      });
    } catch (_) {}
  }

  Future<void> scheduleSleepReminder({
    required DateTime triggerTime,
    required int snoozeMinutes,
    required String title,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('scheduleSleepReminder', {
        'triggerAtMillis': triggerTime.millisecondsSinceEpoch,
        'snoozeMinutes': snoozeMinutes.clamp(5, 30),
        'title': title,
      });
    } catch (_) {}
  }

  Future<void> cancelSleepReminder() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('cancelSleepReminder');
    } catch (_) {}
  }
}
