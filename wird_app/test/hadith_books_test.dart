import 'package:flutter_test/flutter_test.dart';
import 'package:wird_app/features/hadith/data/datasources/hadith_local_data_source.dart';
import 'package:wird_app/features/hadith/presentation/controllers/hadith_audio_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Hadith Books Dataset Tests', () {
    final dataSource = HadithLocalDataSource.instance;

    test('Loads all Hadiths and total count is >= 90', () async {
      final all = await dataSource.getAllHadiths();
      expect(all.length, greaterThanOrEqualTo(90));
      for (final h in all) {
        expect(h.id.isNotEmpty, true);
        expect(h.text.isNotEmpty, true);
        expect(h.takhrij.isNotEmpty, true);
      }
    });

    test('Loads Nawawi 40 hadiths with full 42 items and rich scholarly explanations', () async {
      final nawawi = await dataSource.getHadithsByBook('nawawi_40');
      expect(nawawi.length, 42);
      expect(nawawi.first.number, 1);
      expect(nawawi.last.number, 42);
      expect(nawawi.any((h) => h.id.startsWith('nawawi_')), true);
      expect(nawawi.first.explanation.contains('غريب الألفاظ'), true);
      expect(nawawi.first.explanation.contains('المعنى الإجمالي'), true);
      expect(nawawi.first.explanation.contains('الفوائد والأحكام'), true);
    });

    test('Loads Bukhari & Muslim agreed upon hadiths successfully', () async {
      final bukhari = await dataSource.getHadithsByBook('bukhari_muslim');
      expect(bukhari.length, greaterThanOrEqualTo(6));
      expect(bukhari.any((h) => h.id.startsWith('bukhari_')), true);
    });

    test('Loads Al-Adab Al-Mufrad hadiths successfully', () async {
      final adab = await dataSource.getHadithsByBook('adab_mufrad');
      expect(adab.length, greaterThanOrEqualTo(5));
      expect(adab.any((h) => h.id.startsWith('adab_')), true);
    });

    test('Loads Daily Wird hadiths successfully', () async {
      final daily = await dataSource.getHadithsByBook('daily_wird');
      expect(daily.length, greaterThanOrEqualTo(5));
      expect(daily.any((h) => h.id.startsWith('daily_')), true);
    });

    test('HadithAudioController resolves valid audio URLs for Nawawi 40 hadiths', () async {
      final nawawi = await dataSource.getHadithsByBook('nawawi_40');
      expect(nawawi.isNotEmpty, true);

      final firstHadith = nawawi.first;
      final firstAudio = HadithAudioController.getAudioUrl(firstHadith);
      expect(firstAudio, 'https://archive.org/download/nawawi_Book-audio-mp3/nawawi01.mp3');

      final lastHadith = nawawi.last;
      final lastAudio = HadithAudioController.getAudioUrl(lastHadith);
      expect(lastAudio, 'https://archive.org/download/nawawi_Book-audio-mp3/nawawi42.mp3');
    });
  });
}
