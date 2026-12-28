import 'package:shared_preferences/shared_preferences.dart';
import '../../features/prayer_times/services/notification_service.dart';
import 'wird_audit_sync_helper.dart';

/// Service that provides mindful spiritual reminders to help the user complete their daily Quran wird.
class WirdPursuitService {
  static const String _keyPursuitActive = 'quran_wird_pursuit_active';
  static const String _keyPursuitDate = 'quran_wird_pursuit_date';
  static const String _keyLastNagTimestamp = 'quran_wird_last_nag_ms';
  static const int _nagIntervalMinutes = 60; // Mindful 1 hour reminder interval instead of aggressive nagging

  static String _todayStr() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Check whether pursuit reminder should be active, and if so, trigger a notification.
  static Future<void> checkAndEnforcePursuit() async {
    final isDone = await WirdAuditSyncHelper.isQuranWirdCompletedToday();
    if (isDone) {
      await clearPursuit();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = _todayStr();

    // Clear stale pursuit flag left over from a previous calendar day
    final savedDate = prefs.getString(_keyPursuitDate);
    if (savedDate != null && savedDate != today) {
      await clearPursuit();
    }

    // Check if it's late afternoon/evening (past 17:00)
    final isPastDesignatedTime = now.hour >= 17;
    if (!isPastDesignatedTime) return;

    // Check if we should send a mindful reminder notification
    final lastNag = prefs.getInt(_keyLastNagTimestamp) ?? 0;
    final diffMinutes = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(lastNag)).inMinutes;

    if (diffMinutes >= _nagIntervalMinutes) {
      await prefs.setInt(_keyLastNagTimestamp, DateTime.now().millisecondsSinceEpoch);
      await prefs.setBool(_keyPursuitActive, true);
      await prefs.setString(_keyPursuitDate, today);

      // Trigger reminder notification
      try {
        await NotificationService.instance.showImmediateNotification(
          title: 'تذكير بالورد القرآني لليوم',
          body: 'لا تنسَ نصيبك من كتاب الله اليوم، دقائق يسيرة مع القرآن تملأ يومك بركة ونوراً 📖',
          id: 999111,
        );
      } catch (_) {}
    }
  }

  /// Lifts the pursuit mode and cancels reminder notification.
  static Future<void> clearPursuit() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyPursuitActive, false);
    await prefs.remove(_keyPursuitDate);
    await prefs.remove(_keyLastNagTimestamp);

    try {
      await NotificationService.instance.cancel(999111);
    } catch (_) {}
  }

  /// Check if pursuit mode is currently active for today
  static Future<bool> isPursuitActive() async {
    final prefs = await SharedPreferences.getInstance();
    final isDone = await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs);
    if (isDone) return false;
    final savedDate = prefs.getString(_keyPursuitDate);
    if (savedDate != _todayStr()) {
      return false;
    }
    return prefs.getBool(_keyPursuitActive) ?? false;
  }
}
