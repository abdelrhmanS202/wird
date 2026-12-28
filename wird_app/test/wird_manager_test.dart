import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/features/wird_manager/data/datasources/wird_local_data_source.dart';
import 'package:wird_app/features/wird_manager/data/models/wird_model.dart';
import 'package:wird_app/features/wird_manager/domain/entities/wird_entity.dart';
import 'package:wird_app/features/wird_manager/domain/services/wird_schedule_validator.dart';

void main() {
  group('WirdScheduleValidator Tests', () {
    test('Warns when morning Athkar scheduled in the afternoon', () {
      final warning = WirdScheduleValidator.validate(
        title: 'أذكار الصباح المباركة',
        type: 'custom',
        scheduleType: 'fixed_time',
        selectedHour: 14,
        selectedMinute: 0,
        otherWirds: [],
      );
      expect(warning, contains('أذكار الصباح'));
    });

    test('Warns when evening Athkar scheduled before Asr', () {
      final warning = WirdScheduleValidator.validate(
        title: 'أذكار المساء وحصن المسلم',
        type: 'custom',
        scheduleType: 'fixed_time',
        selectedHour: 11,
        selectedMinute: 0,
        otherWirds: [],
      );
      expect(warning, contains('أذكار المساء'));
    });

    test('Warns on prayer collision within 15 minutes', () {
      final warning = WirdScheduleValidator.validate(
        title: 'قراءة تفسير',
        type: 'reading',
        scheduleType: 'fixed_time',
        selectedHour: 11,
        selectedMinute: 50,
        otherWirds: [],
        prayerTimesMap: {
          'dhuhr': '11:45',
        },
      );
      expect(warning, contains('الظهر'));
      expect(warning, contains('تعارض مع موعد صلاة'));
    });

    test('Warns when sleep wird is scheduled before Isha', () {
      final warning = WirdScheduleValidator.validate(
        title: 'ورد النوم والسكينة',
        type: 'sleep',
        scheduleType: 'fixed_time',
        selectedHour: 17,
        selectedMinute: 30,
        otherWirds: [],
        prayerTimesMap: {
          'isha': '18:20',
        },
      );
      expect(warning, contains('لا يمكن جعل ورد النوم قبل صلاة العشاء'));
    });

    test('Returns null for completely valid schedule', () {
      final warning = WirdScheduleValidator.validate(
        title: 'ورد القرآن الكريم',
        type: 'quran',
        scheduleType: 'fixed_time',
        selectedHour: 6,
        selectedMinute: 30,
        otherWirds: [],
        prayerTimesMap: {
          'fajr': '05:00',
          'dhuhr': '11:45',
        },
      );
      expect(warning, isNull);
    });

    test('Detects circular midnight collision within 15 minutes', () {
      const existingLateNight = WirdEntity(
        id: 99,
        title: 'ورد السحر',
        type: 'custom',
        scheduleType: 'fixed_time',
        fixedTime: '23:55',
      );
      final warning = WirdScheduleValidator.validate(
        title: 'ورد قيام الليل',
        type: 'custom',
        scheduleType: 'fixed_time',
        selectedHour: 0,
        selectedMinute: 5,
        otherWirds: [existingLateNight],
      );
      expect(warning, contains('تعارض في الموعد'));
    });
  });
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

    test('WirdLocalDataSource deduplicates strictly by id while preserving distinct wirds of same type and id 102', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final localDataSource = WirdLocalDataSourceImpl(sharedPreferences: prefs);

      final wirdList = [
        const WirdModel(
          id: 1,
          title: 'رياض الصالحين',
          type: 'hadith',
          targetUnits: 3,
        ),
        const WirdModel(
          id: 1, // duplicate id should be collapsed
          title: 'رياض الصالحين (نسخة مكررة)',
          type: 'hadith',
          targetUnits: 5,
        ),
        const WirdModel(
          id: 3,
          title: 'أذكار الصباح',
          type: 'adhkar',
          targetUnits: 1,
        ),
        const WirdModel(
          id: 4, // distinct adhkar wird must NOT be dropped
          title: 'أذكار المساء',
          type: 'adhkar',
          targetUnits: 1,
        ),
        const WirdModel(
          id: 102, // legitimate server id 102 must NOT be dropped
          title: 'حفظ سورة النور (1-10)',
          type: 'hifz',
          targetUnits: 10,
        ),
      ];

      await localDataSource.cacheWirds(wirdList);
      final cached = await localDataSource.getCachedWirds();

      // 4 distinct IDs (1, 3, 4, 102) must be preserved
      expect(cached.length, 4);
      expect(cached.map((w) => w.id).toList(), containsAll([1, 3, 4, 102]));

      // Clear cache works
      await localDataSource.clearCachedWirds();
      final empty = await localDataSource.getCachedWirds();
      expect(empty.isEmpty, true);
    });
  });
}
