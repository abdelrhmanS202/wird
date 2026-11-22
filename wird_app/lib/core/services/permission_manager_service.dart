import 'dart:io';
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

    // 2. Notifications & Exact Alarms
    bool notifsGranted = false;
    bool exactAlarmGranted = true;
    if (Platform.isAndroid) {
      final notifPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      notifsGranted = await notifPlugin?.areNotificationsEnabled() ?? false;
      exactAlarmGranted = await notifPlugin?.requestExactAlarmsPermission() ?? true;
    } else {
      notifsGranted = true;
    }

    // 3. Android System Permissions via MethodChannel
    bool usageStats = false;
    bool overlay = false;
    bool batteryOpt = false;
    bool guardRunning = false;

    if (Platform.isAndroid) {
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
    if (!Platform.isAndroid) return true;
    final notifPlugin = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await notifPlugin?.requestNotificationsPermission() ?? false;
    await notifPlugin?.requestExactAlarmsPermission();
    return granted;
  }

  // 3. Request Usage Stats (للسوشيال ميديا وحارس الوقت)
  Future<void> requestUsageStatsPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestUsageStats');
    } catch (_) {}
  }

  // 4. Request Draw Over Other Apps (الظهور فوق التطبيقات)
  Future<void> requestOverlayPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestOverlay');
    } catch (_) {}
  }

  // 5. Request Battery Optimization Exemption (إيقاف موفر البطارية للمنبه)
  Future<void> requestBatteryOptimizationPermission() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestBatteryOptimization');
    } catch (_) {}
  }

  // 6. Social Media Guard Service Control
  Future<bool> startSocialGuard() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('startSocialGuard');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopSocialGuard() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('stopSocialGuard');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isSocialGuardRunning() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('isSocialGuardRunning');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Triggers a test mindful reminder immediately (Heads-up notification + floating overlay)
  Future<void> testSocialReminderMessage() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('testSocialReminder');
    } catch (_) {}
  }

  /// Schedules native Android AlarmManager wakeup with loud ringtone & vibration
  Future<void> scheduleNativeTestAlarm({int seconds = 10, String? rawName}) async {
    if (!Platform.isAndroid) return;
    try {
      final ringtone = await RingtoneService.instance.getSelectedRingtone();
      final sound = rawName ?? ringtone.rawName;
      await _channel.invokeMethod('scheduleNativeTestAlarm', {
        'seconds': seconds,
        'rawName': sound,
      });
    } catch (_) {}
  }

  Future<void> stopAlarm() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('stopAlarm');
    } catch (_) {}
  }

  /// Automatically starts the social guard if usage access is permitted
  Future<void> autoStartGuardIfPermitted() async {
    if (!Platform.isAndroid) return;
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
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('updateSocialGuardConfig', {
        'blockDuringWird': blockDuringWird,
        'blockDuringPrayer': blockDuringPrayer,
        'reminderIntervalMinutes': reminderIntervalMinutes.clamp(1, 40),
        'wirdWindows': wirdWindows ?? [],
        'prayerWindows': prayerWindows ?? [],
      });
    } catch (_) {}
  }
}
