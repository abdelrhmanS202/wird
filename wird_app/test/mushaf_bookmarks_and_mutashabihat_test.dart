import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/features/quran/data/services/mushaf_bookmark_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MushafBookmarkService (Guest & User Multi-Bookmarks)', () {
    test('Guest can add multiple bookmarks, rename, delete, restore, and persist across reloads', () async {
      SharedPreferences.setMockInitialValues({});
      final service = MushafBookmarkService.instance;

      await service.loadForUser(userId: 0);
      expect(service.isGuest, isTrue);
      expect(service.bookmarks, isEmpty);

      final bm1 = await service.addBookmark(
        pageNumber: 77,
        label: 'علامة ورد',
        colorKey: 'emerald',
        userId: 0,
      );
      final bm2 = await service.addBookmark(
        pageNumber: 77,
        label: 'علامة حفظ',
        colorKey: 'gold',
        note: 'بداية سورة النساء',
        userId: 0,
      );

      expect(service.bookmarks.length, 2);
      expect(service.bookmarksForPage(77).length, 2);
      expect(bm1.surahName, 'النساء');

      // Rename bookmark
      await service.updateBookmark(bm2.copyWith(label: 'حفظ سورة النساء'));
      expect(
        service.bookmarks.firstWhere((b) => b.id == bm2.id).label,
        'حفظ سورة النساء',
      );

      // Delete & restore
      final removed = await service.deleteBookmark(bm1.id);
      expect(removed?.id, bm1.id);
      expect(service.bookmarks.length, 1);

      await service.restoreBookmark(removed!);
      expect(service.bookmarks.length, 2);

      // Reload as guest and verify persistence
      await service.loadForUser(userId: 0);
      expect(service.bookmarks.length, 2);
    });

    test('Guest bookmarks automatically merge into user account upon sign-in', () async {
      SharedPreferences.setMockInitialValues({});
      final service = MushafBookmarkService.instance;

      await service.loadForUser(userId: 0);
      await service.addBookmark(
        pageNumber: 50,
        label: 'علامة ورد الضيف',
        colorKey: 'crimson',
        userId: 0,
      );
      expect(service.bookmarks.length, 1);

      // Sign in as user 42
      await service.loadForUser(userId: 42);
      expect(service.isGuest, isFalse);
      expect(service.bookmarks.length, 1);
      expect(service.bookmarks.first.pageNumber, 50);
      expect(service.bookmarks.first.label, 'علامة ورد الضيف');
    });
  });
}
