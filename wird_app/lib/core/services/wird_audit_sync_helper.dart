import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Helper to synchronize Quran reading achievements (daily wirds,
/// physical mushaf pledge confirmation, khatmah) with the Daily Spiritual Audit (محاسبة النفس).
class WirdAuditSyncHelper {
  static const String spiritualAuditPrefix = 'spiritual_audit_';
  static const String quranWirdKey = 'wird';
  static const String cachedWirdsKey = 'CACHED_USER_WIRDS';

  static String todayDateStr() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Mark the Quran wird question as completed in today's spiritual audit.
  /// [source] can be:
  /// - 'physical_mushaf_pledge': Read from physical mushaf with oath confirmation.
  /// - 'daily_wird': Completed from daily wird list (app reading, transit, etc.).
  /// - 'khatmah': Logged progress through Khatmah.
  /// - 'manual_audit': Manually marked in the audit sheet.
  static Future<void> markQuranWirdCompletedToday({
    required String source,
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final today = todayDateStr();
    final auditKey = '$spiritualAuditPrefix${today}_$quranWirdKey';
    final completedKey = 'quran_completed_audit_$today';
    final sourceKey = 'quran_completed_source_$today';

    await prefs.setBool(auditKey, true);
    await prefs.setBool(completedKey, true);
    await prefs.setString(sourceKey, source);
  }

  /// Mark the Quran wird question as uncompleted in today's spiritual audit.
  static Future<void> markQuranWirdUncompletedToday({
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final today = todayDateStr();
    final auditKey = '$spiritualAuditPrefix${today}_$quranWirdKey';
    final completedKey = 'quran_completed_audit_$today';
    final sourceKey = 'quran_completed_source_$today';

    await prefs.setBool(auditKey, false);
    await prefs.setBool(completedKey, false);
    await prefs.remove(sourceKey);
  }

  /// Check whether today's Quran wird has been completed or pledged.
  static Future<bool> isQuranWirdCompletedToday({
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final today = todayDateStr();

    // 1. Direct spiritual audit flag
    final auditDone = prefs.getBool('$spiritualAuditPrefix${today}_$quranWirdKey');
    if (auditDone == true) return true;

    // 2. Explicit completion flag
    final explicitDone = prefs.getBool('quran_completed_audit_$today');
    if (explicitDone == true) return true;

    // 3. Check cached wirds from storage
    try {
      final cachedStr = prefs.getString(cachedWirdsKey);
      if (cachedStr != null) {
        final List<dynamic> list = json.decode(cachedStr);
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final type = item['type']?.toString().toLowerCase() ?? '';
            final title = item['title']?.toString() ?? '';
            final lastCompletedDate = item['last_completed_date']?.toString();

            final isQuran = type == 'quran' || title.contains('قرآن') || title.contains('مصحف');
            if (isQuran && lastCompletedDate == today) {
              return true;
            }
          }
        }
      }
    } catch (_) {}

    return false;
  }

  /// Get a user-friendly Arabic explanation of how the Quran wird was completed today.
  static Future<String?> getQuranCompletionReasonToday({
    SharedPreferences? preferences,
  }) async {
    final prefs = preferences ?? await SharedPreferences.getInstance();
    final today = todayDateStr();
    final source = prefs.getString('quran_completed_source_$today');

    if (source == 'physical_mushaf_pledge') {
      return 'تم الاحتساب تلقائياً بناءً على إقرارك بقراءة المصحف الورقي بالقسم';
    } else if (source == 'khatmah') {
      return 'تم الاحتساب تلقائياً لإنجازك ورد الختمة اليومية';
    } else if (source == 'daily_wird') {
      return 'تم الاحتساب تلقائياً لإنجازك الورد القرآني اليومي';
    } else if (source == 'manual_audit') {
      return 'تم التأكيد يدوياً في محاسبة النفس';
    }

    final isDone = await isQuranWirdCompletedToday(preferences: prefs);
    if (isDone) {
      return 'تم الاحتساب تلقائياً لإنجازك ورد القرآن لليوم';
    }

    return null;
  }
}
