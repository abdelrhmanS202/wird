import 'package:shared_preferences/shared_preferences.dart';
import '../../features/prayer_times/services/notification_service.dart';
import '../../features/protection/data/datasources/protection_native_data_source.dart';
import 'wird_audit_sync_helper.dart';

/// Service that persistently reminds the user and enforces distraction blocking
/// until the Quran wird is completed or verified via voice oath.
class WirdPursuitService {
  static const String _keyPursuitActive = 'quran_wird_pursuit_active';
  static const String _keyLastNagTimestamp = 'quran_wird_last_nag_ms';
  static const int _nagIntervalMinutes = 15;

  static final ProtectionNativeDataSource _nativeProtection = ProtectionNativeDataSourceImpl();

  /// Check whether pursuit should be active, and if so, trigger reminders and blocking.
  static Future<void> checkAndEnforcePursuit() async {
    final isDone = await WirdAuditSyncHelper.isQuranWirdCompletedToday();
    if (isDone) {
      await clearPursuit();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    // Check if it's afternoon/evening (past 16:00) or past scheduled time
    final isPastDesignatedTime = now.hour >= 16;
    if (!isPastDesignatedTime) return;

    // Activate pursuit mode
    await prefs.setBool(_keyPursuitActive, true);

    // Enforce temporary entertainment distraction block
    try {
      await _nativeProtection.startAppGuard(
        blockedPackages: [
          'com.facebook.katana',
          'com.instagram.android',
          'com.zhiliaoapp.musically',
          'com.ss.android.ugc.trill',
          'com.twitter.android',
        ],
      );
    } catch (_) {}

    // Check if we should send a persistent reminder notification
    final lastNag = prefs.getInt(_keyLastNagTimestamp) ?? 0;
    final diffMinutes = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastNag)).inMinutes;

    if (diffMinutes >= _nagIntervalMinutes) {
      await prefs.setInt(_keyLastNagTimestamp, DateTime.now().millisecondsSinceEpoch);

      // Trigger reminder notification
      try {
        await NotificationService.instance.showImmediateNotification(
          title: 'وردك القرآني ينتظرك في ذمتك',
          body: 'تطبيقات المشتتات مقفلة حتى تؤدي وردك اليومي أو تؤكد إتمامه بقسمك الصوتي.',
          id: 999111,
        );
      } catch (_) {}
    }
  }

  /// Lifts the pursuit mode, cancels persistent notifications, and clears distraction block.
  static Future<void> clearPursuit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPursuitActive, false);
    await prefs.remove(_keyLastNagTimestamp);

    try {
      await NotificationService.instance.cancel(999111);
      await _nativeProtection.stopAppGuard();
    } catch (_) {}
  }

  /// Check if pursuit mode is currently active
  static Future<bool> isPursuitActive() async {
    final prefs = await SharedPreferences.getInstance();
    final isDone = await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs);
    if (isDone) return false;
    return prefs.getBool(_keyPursuitActive) ?? false;
  }
}
