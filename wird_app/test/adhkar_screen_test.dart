import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/features/adhkar/presentation/screens/adhkar_screen.dart';
import 'package:wird_app/features/adhkar/data/datasources/adhkar_local_data_source.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AdhkarLocalDataSource.instance.init(forceRefresh: true);
  });

  final categoriesToTest = [
    'sleep',
    'after_prayer',
    'masjid',
    'waking_up',
    'quranic_dua',
    'prophetic_dua',
    'ruqyah',
    'travel',
    'sabah',
    'masaa',
  ];

  for (final category in categoriesToTest) {
    testWidgets('AdhkarScreen renders successfully for category: $category', (tester) async {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, child) => MaterialApp(
            home: AdhkarScreen(initialCategory: category),
          ),
        ),
      );

      for (int i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      final items = await AdhkarLocalDataSource.instance.getAdhkarByCategory(category);
      expect(items.isNotEmpty, isTrue, reason: 'Items for $category must not be empty');

      // Verify the badge counter
      expect(find.text('0 / ${items.length} ذكراً'), findsOneWidget);

      // Verify first item title
      expect(find.text(items.first.title), findsOneWidget);

      // ignore: avoid_print
      print('✅ نجح عرض قسم [$category] بعدد ${items.length} ذكراً. أول ذكر: "${items.first.title}"');
    });
  }
}
