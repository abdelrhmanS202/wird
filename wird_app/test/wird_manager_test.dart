import 'package:flutter_test/flutter_test.dart';
import 'package:wird_app/features/wird_manager/data/models/wird_model.dart';
import 'package:wird_app/features/wird_manager/domain/entities/wird_entity.dart';

void main() {
  group('WirdEntity & WirdModel Tests', () {
    test('Correctly calculates page ranges when not completed today', () {
      const wird = WirdEntity(
        id: 1,
        title: 'ورد القرآن الكريم',
        type: 'quran',
        currentPage: 1,
        targetUnits: 5,
        unitLabel: 'صفحة',
      );

      expect(wird.isCompletedToday, false);
      expect(wird.todayStartPage, 1);
      expect(wird.todayEndPage, 5);
      expect(wird.remainingQuranPages, 603);
      expect(wird.estimatedDaysToFinish, 121);
    });

    test('Completed today preserves today read range and does NOT jump to next target today', () {
      final now = DateTime.now();
      final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final wird = WirdEntity(
        id: 1,
        title: 'ورد القرآن الكريم',
        type: 'quran',
        currentPage: 6, // Next start page
        todayCompletedFromPage: 1,
        todayCompletedToPage: 5,
        lastCompletedDate: todayStr,
        targetUnits: 5,
        unitLabel: 'صفحة',
      );

      expect(wird.isCompletedToday, true);
      // While today is still today, it shows what was accomplished today:
      expect(wird.todayStartPage, 1);
      expect(wird.todayEndPage, 5);
    });

    test('Extra reading updates end page and next start page correctly', () {
      final now = DateTime.now();
      final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // After reading extra up to page 8, next start is 9
      final wird = WirdEntity(
        id: 1,
        title: 'ورد القرآن الكريم',
        type: 'quran',
        currentPage: 9, // Tomorrow will start at 9
        todayCompletedFromPage: 1,
        todayCompletedToPage: 8,
        lastCompletedDate: todayStr,
        targetUnits: 5,
        unitLabel: 'صفحة',
      );

      expect(wird.isCompletedToday, true);
      expect(wird.todayStartPage, 1);
      expect(wird.todayEndPage, 8);
    });

    test('Schedule filtering: every_other_day logic', () {
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      final yesterdayStr = '${yesterday.year.toString().padLeft(4, '0')}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

      final offDayWird = WirdEntity(
        id: 2,
        title: 'ورد يوم ويوم',
        type: 'reading',
        frequency: 'every_other_day',
        lastCompletedDate: yesterdayStr,
      );

      // Was completed yesterday, so today is an OFF day -> should NOT be due today!
      expect(offDayWird.isDueToday, false);

      final twoDaysAgo = now.subtract(const Duration(days: 2));
      final twoDaysAgoStr = '${twoDaysAgo.year.toString().padLeft(4, '0')}-${twoDaysAgo.month.toString().padLeft(2, '0')}-${twoDaysAgo.day.toString().padLeft(2, '0')}';

      final dueDayWird = WirdEntity(
        id: 3,
        title: 'ورد يوم ويوم',
        type: 'reading',
        frequency: 'every_other_day',
        lastCompletedDate: twoDaysAgoStr,
      );

      // Was completed 2 days ago, so today is DUE!
      expect(dueDayWird.isDueToday, true);
    });

    test('WirdModel JSON serialization and deserialization with custom days', () {
      final model = WirdModel(
        id: 200,
        title: 'سلسلة يوتيوب فقهية',
        type: 'youtube',
        scheduleType: 'prayer_linked',
        prayerName: 'العصر',
        targetUnits: 1,
        unitLabel: 'فيديو',
        frequency: 'custom_days',
        selectedDays: const [0, 2, 4],
        mediaLink: 'https://youtube.com/watch?v=example',
        currentPage: 1,
        pendingPhysicalPledge: false,
        isActive: true,
      );

      final json = model.toJson();
      expect(json['title'], 'سلسلة يوتيوب فقهية');
      expect(json['type'], 'youtube');
      expect(json['selected_days'], [0, 2, 4]);
      expect(json['media_link'], 'https://youtube.com/watch?v=example');

      final fromJson = WirdModel.fromJson(json);
      expect(fromJson.id, 200);
      expect(fromJson.selectedDays, [0, 2, 4]);
      expect(fromJson.mediaLink, 'https://youtube.com/watch?v=example');
    });
  });
}
