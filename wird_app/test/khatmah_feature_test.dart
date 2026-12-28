import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/features/khatmah/data/datasources/khatmah_local_data_source.dart';
import 'package:wird_app/features/khatmah/data/models/khatmah_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Khatmah Entity & Model Tests', () {
    test('KhatmahModel displayTitle returns custom title if provided or fallback', () {
      final custom = KhatmahModel(
        id: 101,
        title: 'ختمة شهر رمضان المبارك',
        targetDays: 30,
        startPage: 1,
        currentPage: 1,
        dailyTargetPages: 20,
        startDate: DateTime.now(),
        expectedEndDate: DateTime.now().add(const Duration(days: 30)),
        isCompleted: false,
      );
      expect(custom.displayTitle, 'ختمة شهر رمضان المبارك');

      final fallback = KhatmahModel(
        id: 102,
        title: null,
        targetDays: 60,
        startPage: 1,
        currentPage: 1,
        dailyTargetPages: 10,
        startDate: DateTime.now(),
        expectedEndDate: DateTime.now().add(const Duration(days: 60)),
        isCompleted: false,
      );
      expect(fallback.displayTitle, 'ختمة الـ 60 يوماً');
    });

    test('KhatmahModel JSON roundtrip preserves all attributes including title', () {
      final model = KhatmahModel(
        id: 55,
        title: 'ختمة التدبر والتأمل',
        targetDays: 45,
        startPage: 20,
        currentPage: 25,
        dailyTargetPages: 13,
        startDate: DateTime(2026, 11, 21),
        expectedEndDate: DateTime(2027, 1, 5),
        isCompleted: false,
        bonusPages: 5,
      );

      final json = model.toJson();
      final fromJson = KhatmahModel.fromJson(json);

      expect(fromJson.id, 55);
      expect(fromJson.title, 'ختمة التدبر والتأمل');
      expect(fromJson.targetDays, 45);
      expect(fromJson.startPage, 20);
      expect(fromJson.currentPage, 25);
      expect(fromJson.dailyTargetPages, 13);
      expect(fromJson.isCompleted, false);
      expect(fromJson.bonusPages, 5);
    });

    test('Starting page calculation properly computes remaining pages and daily targets', () {
      // Start from Surah Al-Kahf (page 293)
      const startPage = 293;
      const targetDays = 30;
      final remaining = (604 - startPage + 1).clamp(1, 604);
      final dailyTarget = (remaining / targetDays).ceil().clamp(1, 604);

      expect(remaining, 312); // pages 293 to 604 inclusive
      expect(dailyTarget, 11); // 312 / 30 = 10.4 -> 11 pages/day
    });
  });

  group('Khatmah Local Data Source Tests', () {
    late SharedPreferences prefs;
    late KhatmahLocalDataSource localDataSource;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      localDataSource = KhatmahLocalDataSourceImpl(sharedPreferences: prefs);
    });

    test('Loads default khatmah when cache is empty', () async {
      final khatmah = await localDataSource.getLastKhatmah();
      expect(khatmah.id, 1);
      expect(khatmah.targetDays, 30);
      expect(khatmah.isCompleted, false);

      final all = await localDataSource.getAllKhatmahs();
      expect(all.length, 1);
    });

    test('Can save multiple khatmahs and switch active khatmah', () async {
      final first = KhatmahModel(
        id: 1,
        title: 'الختمة الأولى',
        targetDays: 30,
        startPage: 1,
        currentPage: 10,
        dailyTargetPages: 20,
        startDate: DateTime.now(),
        expectedEndDate: DateTime.now().add(const Duration(days: 30)),
        isCompleted: false,
      );

      final second = KhatmahModel(
        id: 2,
        title: 'الختمة الثانية السريعة',
        targetDays: 15,
        startPage: 100,
        currentPage: 100,
        dailyTargetPages: 34,
        startDate: DateTime.now(),
        expectedEndDate: DateTime.now().add(const Duration(days: 15)),
        isCompleted: false,
      );

      await localDataSource.cacheKhatmah(first);
      await localDataSource.cacheKhatmah(second);

      final all = await localDataSource.getAllKhatmahs();
      expect(all.length, 2);

      // Set first as active
      final activated = await localDataSource.setActiveKhatmah(1);
      expect(activated.id, 1);
      expect(activated.isActive, true);
      expect(activated.isCompleted, false);

      // Verify second is deactivated WITHOUT corrupting its isCompleted flag
      final updatedAll = await localDataSource.getAllKhatmahs();
      final sec = updatedAll.firstWhere((k) => k.id == 2);
      expect(sec.isActive, false);
      expect(sec.isCompleted, false);
    });

    test('Can delete a khatmah from local cache', () async {
      final item = KhatmahModel(
        id: 99,
        title: 'ختمة للحذف',
        targetDays: 30,
        startPage: 1,
        currentPage: 1,
        dailyTargetPages: 20,
        startDate: DateTime.now(),
        expectedEndDate: DateTime.now().add(const Duration(days: 30)),
        isCompleted: false,
      );

      await localDataSource.cacheKhatmah(item);
      var all = await localDataSource.getAllKhatmahs();
      expect(all.any((k) => k.id == 99), true);

      await localDataSource.deleteKhatmah(99);
      all = await localDataSource.getAllKhatmahs();
      expect(all.any((k) => k.id == 99), false);
    });
  });
}
