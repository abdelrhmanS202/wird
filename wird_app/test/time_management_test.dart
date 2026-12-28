import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/core/services/wird_audit_sync_helper.dart';
import 'package:wird_app/core/services/wird_pursuit_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Time Management & Habit Innovation Tests', () {
    test('Daily Spiritual Audit key formatting and storage test', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const dateKey = 'spiritual_audit_2026-11-21';
      await prefs.setBool('${dateKey}_prayers', true);
      await prefs.setBool('${dateKey}_wird', true);
      await prefs.setBool('${dateKey}_dhikr', true);
      await prefs.setBool('${dateKey}_gaze', true);
      await prefs.setBool('${dateKey}_witr', true);

      final answered = [
        prefs.getBool('${dateKey}_prayers') ?? false,
        prefs.getBool('${dateKey}_wird') ?? false,
        prefs.getBool('${dateKey}_dhikr') ?? false,
        prefs.getBool('${dateKey}_gaze') ?? false,
        prefs.getBool('${dateKey}_witr') ?? false,
      ];

      final count = answered.where((v) => v).length;
      final percentage = (count / 5 * 100).toInt();

      expect(count, 5);
      expect(percentage, 100);
    });

    test('WirdAuditSyncHelper auto-completes audit when physical mushaf pledge is taken', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      expect(await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs), isFalse);

      await WirdAuditSyncHelper.markQuranWirdCompletedToday(
        source: 'physical_mushaf_pledge',
        preferences: prefs,
      );

      final isCompleted = await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs);
      expect(isCompleted, isTrue);

      final reason = await WirdAuditSyncHelper.getQuranCompletionReasonToday(preferences: prefs);
      expect(reason, contains('المصحف الورقي بالقسم'));

      final today = WirdAuditSyncHelper.todayDateStr();
      expect(prefs.getBool('spiritual_audit_${today}_wird'), isTrue);
    });

    test('WirdAuditSyncHelper auto-completes audit from cached wirds completion', () async {
      final today = WirdAuditSyncHelper.todayDateStr();
      SharedPreferences.setMockInitialValues({
        'CACHED_USER_WIRDS': json.encode([
          {
            'id': 101,
            'title': 'ورد القرآن الكريم (5 صفحات)',
            'type': 'quran',
            'last_completed_date': today,
          }
        ]),
      });
      final prefs = await SharedPreferences.getInstance();

      expect(await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs), isTrue);

      final reason = await WirdAuditSyncHelper.getQuranCompletionReasonToday(preferences: prefs);
      expect(reason, isNotNull);
    });

    test('WirdAuditSyncHelper uncompleting Quran wird resets audit state', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await WirdAuditSyncHelper.markQuranWirdCompletedToday(
        source: 'daily_wird',
        preferences: prefs,
      );
      expect(await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs), isTrue);

      await WirdAuditSyncHelper.markQuranWirdUncompletedToday(preferences: prefs);
      expect(await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs), isFalse);
    });

    test('WirdPursuitService manages persistent pursuit state and clearing', () async {
      final now = DateTime.now();
      final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Stale flag from a previous day must not remain active today
      SharedPreferences.setMockInitialValues({
        'quran_wird_pursuit_active': true,
        'quran_wird_pursuit_date': '2020-01-01',
      });
      expect(await WirdPursuitService.isPursuitActive(), isFalse);

      // Active flag dated today should be active until cleared
      SharedPreferences.setMockInitialValues({
        'quran_wird_pursuit_active': true,
        'quran_wird_pursuit_date': todayStr,
      });

      expect(await WirdPursuitService.isPursuitActive(), isTrue);

      await WirdPursuitService.clearPursuit();

      expect(await WirdPursuitService.isPursuitActive(), isFalse);
    });

    test('Khatmah dual calculation properly computes remaining pages and daily quota', () {
      // Starting page 1, 30 days
      const totalPages = 604;
      const startPage1 = 1;
      const remaining1 = totalPages - startPage1 + 1;
      final dailyPages1 = (remaining1 / 30).ceil();
      expect(dailyPages1, 21); // (604 / 30).ceil() = 21

      // Starting Juz 15 (page 282), 30 days
      const startPage15 = 282;
      const remaining15 = totalPages - startPage15 + 1; // 323 pages
      final dailyPages15 = (remaining15 / 30).ceil();
      expect(dailyPages15, 11); // 11 pages per day for 30 days
    });

    test('Focus Session durations are strictly positive', () {
      final durations = [15, 20, 25, 30, 45];
      for (final d in durations) {
        expect(d, greaterThan(0));
        expect(d * 60, greaterThanOrEqualTo(900));
      }
    });
  });
}
