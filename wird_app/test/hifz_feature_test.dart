import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/features/hifz/data/datasources/hifz_local_data_source.dart';
import 'package:wird_app/features/hifz/data/models/hifz_plan_model.dart';
import 'package:wird_app/features/hifz/presentation/services/quran_speech_service.dart';
import 'package:wird_app/features/quran/data/datasources/quran_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await QuranDataSource.loadQuranData();
  });

  group('Hifz Entity & Model Tests', () {
    test('HifzPlanModel calculations and progress', () {
      const plan = HifzPlanModel(
        id: 1,
        title: 'حفظ سورة البقرة (1-5)',
        surahNumber: 2,
        surahName: 'البقرة',
        startAyah: 1,
        endAyah: 5,
        totalAyahs: 5,
        targetRepeats: 10,
        completedRepeats: 5,
        progressPercentage: 0.5,
        selectedSheikhId: 'minshawy',
        echoPauseEnabled: true,
        echoPauseSeconds: 3,
        status: 'in_progress',
        masteryScore: 80,
        isActive: true,
      );

      expect(plan.totalAyahs, 5);
      expect(plan.progressPercentage, 0.5);
      expect(plan.isCompleted, false);
      expect(plan.rangeDescription, contains('سورة البقرة: من الآية 1 إلى الآية 5'));
    });

    test('HifzPlanModel JSON roundtrip preserves all attributes', () {
      final now = DateTime.now();
      final plan = HifzPlanModel(
        id: 102,
        title: 'حفظ سورة الكهف',
        surahNumber: 18,
        surahName: 'الكهف',
        startAyah: 1,
        endAyah: 10,
        totalAyahs: 10,
        targetRepeats: 7,
        completedRepeats: 7,
        progressPercentage: 1.0,
        selectedSheikhId: 'husary',
        echoPauseEnabled: true,
        echoPauseSeconds: 5,
        status: 'completed',
        masteryScore: 95,
        isActive: true,
        lastPracticedAt: now,
      );

      final json = plan.toJson();
      final fromJson = HifzPlanModel.fromJson(json);

      expect(fromJson.id, plan.id);
      expect(fromJson.title, plan.title);
      expect(fromJson.surahNumber, plan.surahNumber);
      expect(fromJson.surahName, plan.surahName);
      expect(fromJson.startAyah, plan.startAyah);
      expect(fromJson.endAyah, plan.endAyah);
      expect(fromJson.targetRepeats, plan.targetRepeats);
      expect(fromJson.completedRepeats, plan.completedRepeats);
      expect(fromJson.isCompleted, true);
      expect(fromJson.selectedSheikhId, plan.selectedSheikhId);
      expect(fromJson.status, 'completed');
      expect(fromJson.masteryScore, 95);
    });
  });

  group('Hifz Local Data Source Tests', () {
    late SharedPreferences prefs;
    late HifzLocalDataSourceImpl localDataSource;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      localDataSource = HifzLocalDataSourceImpl(sharedPreferences: prefs);
    });

    test('Caches and retrieves current Hifz plan', () async {
      const plan = HifzPlanModel(
        id: 1,
        title: 'حفظ الفاتحة',
        surahNumber: 1,
        surahName: 'الفاتحة',
        startAyah: 1,
        endAyah: 7,
        totalAyahs: 7,
        targetRepeats: 5,
        completedRepeats: 2,
        progressPercentage: 0.4,
        selectedSheikhId: 'minshawy',
        echoPauseEnabled: true,
        echoPauseSeconds: 3,
        status: 'in_progress',
        masteryScore: 0,
        isActive: true,
      );

      await localDataSource.cacheCurrentPlan(plan);
      final retrieved = await localDataSource.getCachedCurrentPlan();

      expect(retrieved, isNotNull);
      expect(retrieved!.id, 1);
      expect(retrieved.surahName, 'الفاتحة');
      expect(retrieved.startAyah, 1);
      expect(retrieved.endAyah, 7);
    });

    test('Caches and retrieves all Hifz plans list', () async {
      final list = [
        const HifzPlanModel(
          id: 1,
          title: 'خطة 1',
          surahNumber: 1,
          surahName: 'الفاتحة',
          startAyah: 1,
          endAyah: 7,
          totalAyahs: 7,
          targetRepeats: 5,
          completedRepeats: 5,
          progressPercentage: 1.0,
          selectedSheikhId: 'minshawy',
          echoPauseEnabled: true,
          echoPauseSeconds: 3,
          status: 'completed',
          masteryScore: 100,
          isActive: false,
        ),
        const HifzPlanModel(
          id: 2,
          title: 'خطة 2',
          surahNumber: 2,
          surahName: 'البقرة',
          startAyah: 1,
          endAyah: 5,
          totalAyahs: 5,
          targetRepeats: 10,
          completedRepeats: 3,
          progressPercentage: 0.3,
          selectedSheikhId: 'dossari',
          echoPauseEnabled: true,
          echoPauseSeconds: 3,
          status: 'in_progress',
          masteryScore: 60,
          isActive: true,
        ),
      ];

      await localDataSource.cachePlans(list);
      final retrievedList = await localDataSource.getCachedPlans();

      expect(retrievedList.length, 2);
      expect(retrievedList[0].id, 1);
      expect(retrievedList[1].id, 2);
      expect(retrievedList[1].surahName, 'البقرة');
    });
  });

  group('Quran Data Source Ayah Range Lookup', () {
    test('getAyahsRange retrieves ayahs when present or empty gracefully', () {
      final range = QuranDataSource.getAyahsRange(1, 1, 7);
      // Even if dataset is loaded or fallback, it returns a valid list
      expect(range, isA<List>());
    });

    test('getPageForSurahAndAyah returns correct page', () {
      final page = QuranDataSource.getPageForSurahAndAyah(1, 1);
      expect(page, 1);
      final pageBaqarah = QuranDataSource.getPageForSurahAndAyah(2, 1);
      expect(pageBaqarah, 2);
    });
  });

  group('Quran Speech Alignment & Normalization Tests', () {
    test('normalizeArabic properly removes Tashkeel and stops', () {
      const quranic = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ۝١';
      final normalized = QuranSpeechService.normalizeArabic(quranic);
      expect(normalized, 'بسم الله الرحمن الرحيم');
    });

    test('isWordMatch fuzzy matches spoken dialect variants', () {
      expect(QuranSpeechService.isWordMatch('بسم', 'بِسۡمِ'), true);
      expect(QuranSpeechService.isWordMatch('الله', 'ٱللَّهِ'), true);
      expect(QuranSpeechService.isWordMatch('الرحمن', 'ٱلرَّحۡمَٰنِ'), true);
      expect(QuranSpeechService.isWordMatch('الرحيم', 'ٱلرَّحِيمِ'), true);
      expect(QuranSpeechService.isWordMatch('وبسم', 'بِسۡمِ'), true); // prefix waw
    });
  });

  group('Quran Sequential Recitation & Surah Lock Verification Tests', () {
    test('Correctly retrieves sequential Ayahs for Surat Al-Fatiha', () {
      final ayah1 = QuranDataSource.getAyah(1, 1);
      final ayah2 = QuranDataSource.getAyah(1, 2);
      final ayah3 = QuranDataSource.getAyah(1, 3);

      expect(ayah1, isNotNull);
      expect(ayah2, isNotNull);
      expect(ayah3, isNotNull);

      expect(QuranSpeechService.normalizeArabic(ayah1!.text), contains('بسم الله الرحمن الرحيم'));
      expect(QuranSpeechService.normalizeArabic(ayah2!.text), contains('الحمد لله رب العالمين'));
      expect(QuranSpeechService.normalizeArabic(ayah3!.text), contains('الرحمن الرحيم'));
    });

    test('Sequential check distinguishes expected next Ayah from out-of-order Ayah', () {
      final expectedNext = QuranDataSource.getAyah(1, 3);
      expect(expectedNext, isNotNull);

      final normExpected = QuranSpeechService.normalizeArabic(expectedNext!.text);
      final correctSpoken = QuranSpeechService.normalizeArabic('الرحمن الرحيم');
      final incorrectSpoken = QuranSpeechService.normalizeArabic('قل اعوذ برب الناس');

      expect(normExpected.contains(correctSpoken), true);
      expect(normExpected.contains(incorrectSpoken), false);
    });
  });

  group('Smart Priority Search & Fresh Start Surah Transition Tests', () {
    test('Reciting Al-Kawthar while on At-Takathur priority page jumps to Al-Kawthar without false page locking', () {
      // Priority page 600 contains Surat At-Takathur
      final match = QuranDataSource.findAyahBySpokenText(
        'إنا أعطيناك الكوثر',
        priorityPage: 600,
      );

      expect(match, isNotNull);
      expect(match!.page, 602); // Surat Al-Kawthar is on page 602
      expect(match.numberInSurah, 1);
    });

    test('Reciting At-Takathur while on At-Takathur priority page prioritizes current page', () {
      final match = QuranDataSource.findAyahBySpokenText(
        'ألهاكم التكاثر',
        priorityPage: 600,
      );

      expect(match, isNotNull);
      expect(match!.page, 600);
      expect(match.numberInSurah, 1);
    });

    test('Reciting 2-word opening from another Surah jumps across Quran correctly', () {
      final match = QuranDataSource.findAyahBySpokenText(
        'إنا أعطيناك',
        priorityPage: 600,
      );

      expect(match, isNotNull);
      expect(match!.page, 602);
      expect(match.numberInSurah, 1);
    });

    test('Reciting Surat Al-Ikhlas from Al-Fatiha jumps to page 604', () {
      final match = QuranDataSource.findAyahBySpokenText(
        'قل هو الله أحد',
        priorityPage: 1,
      );

      expect(match, isNotNull);
      expect(match!.page, 604);
      expect(match.numberInSurah, 1);
    });
  });

  group('Strict Word-by-Word & Character Recitation Alignment Tests', () {
    test('isStrictWordMatch detects extra letters and character substitutions', () {
      expect(QuranSpeechService.isStrictWordMatch('ذلك', 'ذَٰلِكَ'), true);
      expect(QuranSpeechService.isStrictWordMatch('وذلك', 'ذَٰلِكَ'), false); // Extra 'و'
      expect(QuranSpeechService.isStrictWordMatch('يعلمون', 'تَعْلَمُونَ'), false); // Letter substitution
      expect(QuranSpeechService.isStrictWordMatch('فقال', 'قَالَ'), false); // Extra 'ف'
      expect(QuranSpeechService.isStrictWordMatch('الصلاة', 'ٱلصَّلَوٰةَ'), true); // Uthmanic normalization
    });

    test('alignWordsStrictly flags mismatch on extra letter like "وذلك" instead of "ذلك"', () {
      final targetWords = QuranSpeechService.normalizeArabic('ذَٰلِكَ ٱلْكِتَٰبُ لَا رَيْبَ ۛ فِيهِ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      final spokenWithExtraWaw = ['وذلك', 'الكتاب'];
      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenWithExtraWaw,
        confirmedCount: 0,
      );

      expect(result.hasMismatch, true);
      expect(result.expectedWord, 'ذلك');
      expect(result.spokenWord, 'وذلك');
      expect(result.matchedWordsCount, 2);
    });

    test('alignWordsStrictly advances smoothly on correct recitation', () {
      final targetWords = QuranSpeechService.normalizeArabic('ذَٰلِكَ ٱلْكِتَٰبُ لَا رَيْبَ ۛ فِيهِ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      final spokenCorrect = ['ذلك', 'الكتاب'];
      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenCorrect,
        confirmedCount: 0,
      );

      expect(result.hasMismatch, false);
      expect(result.matchedWordsCount, 2);
      expect(result.isComplete, false);
    });

    test('alignWordsStrictly flags mismatch when user skips words in the middle of an Ayah', () {
      final targetWords = QuranSpeechService.normalizeArabic(
        'ٱلَّذِينَ يُؤْمِنُونَ بِٱلْغَيْبِ وَيُقِيمُونَ ٱلصَّلَوٰةَ وَمِمَّا رَزَقْنَٰهُمْ يُنفِقُونَ',
      ).split(' ').where((w) => w.isNotEmpty).toList();

      // Recited first 3 words ("الذين", "يؤمنون", "بالغيب")
      const confirmedCount = 3;

      // User skips "ويقيمون الصلاة" and speaks "ومما رزقناهم"
      final spokenSkipped = ['ومما', 'رزقناهم'];
      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenSkipped,
        confirmedCount: confirmedCount,
      );

      expect(result.hasMismatch, true);
      expect(result.expectedWord, 'ويقيمون');
      expect(result.spokenWord, 'ومما');
    });

    test('cleanRecitationPrefixes correctly strips opening Istiadhah and Basmalah', () {
      final withIstiadhah = ['اعوذ', 'بالله', 'من', 'الشيطان', 'الرجيم', 'الم'];
      final cleaned1 = QuranSpeechService.cleanRecitationPrefixes(
        withIstiadhah,
        surahNumber: 2,
        ayahNumberInSurah: 1,
      );
      expect(cleaned1, ['الم']);

      final withBasmalah = ['بسم', 'الله', 'الرحمن', 'الرحيم', 'الم'];
      final cleaned2 = QuranSpeechService.cleanRecitationPrefixes(
        withBasmalah,
        surahNumber: 2,
        ayahNumberInSurah: 1,
      );
      expect(cleaned2, ['الم']);
    });

    test('alignWordsStrictly does not trigger false mismatch when user pauses and STT echoes previously recited sub-phrases', () {
      final targetWords = QuranSpeechService.normalizeArabic('ذَٰلِكَ ٱلْكِتَٰبُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى لِّلْمُتَّقِينَ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      // User recited 5 words ("ذلك", "الكتاب", "لا", "ريب", "فيه") and paused to breathe
      const confirmedCount = 5;

      // STT echoes the trailing sub-sequence: "لا ريب فيه"
      final pauseEchoSubphrase = ['لا', 'ريب', 'فيه'];
      final result1 = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: pauseEchoSubphrase,
        confirmedCount: confirmedCount,
      );

      expect(result1.hasMismatch, false);
      expect(result1.matchedWordsCount, confirmedCount);

      // STT echoes the full phrase from the beginning: "ذلك الكتاب لا ريب فيه"
      final pauseEchoFull = ['ذلك', 'الكتاب', 'لا', 'ريب', 'فيه'];
      final result2 = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: pauseEchoFull,
        confirmedCount: confirmedCount,
      );

      expect(result2.hasMismatch, false);
      expect(result2.matchedWordsCount, confirmedCount);
    });

    test('alignWordsStrictly on completed Ayah does not trigger mismatch on trailing echoes', () {
      final targetWords = QuranSpeechService.normalizeArabic('ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      // Ayah is already completely recited (4 words)
      const confirmedCount = 4;

      // User pauses at end of Ayah, STT echoes trailing "رب العالمين"
      final trailingEcho = ['رب', 'العالمين'];
      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: trailingEcho,
        confirmedCount: confirmedCount,
      );

      expect(result.hasMismatch, false);
      expect(result.isComplete, true);
      expect(result.matchedWordsCount, confirmedCount);
    });

    test('alignWordsStrictly recognizes in-flight partial words without triggering premature mismatch', () {
      final targetWords = QuranSpeechService.normalizeArabic('ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      const confirmedCount = 2; // "اهدنا", "الصراط"

      // User is mid-pronunciation of "المستقيم", STT sends "المست"
      final inFlight = ['المست'];
      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: inFlight,
        confirmedCount: confirmedCount,
      );

      expect(result.hasMismatch, false);
      expect(result.isInFlightPrefix, true);
    });

    test('alignWordsStrictly finds alignment in cumulative multi-Ayah spoken stream without freezing', () {
      final ayah2Target = QuranSpeechService.normalizeArabic('ٱلَّذِى خَلَقَ ٱلْمَوْتَ وَٱلْحَيَوٰةَ لِيَبْلُوَكُمْ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      // Cumulative speech stream containing Ayah 1 followed by start of Ayah 2
      final cumulativeStream = [
        'تبارك', 'الذي', 'بيده', 'الملك', 'وهو', 'على', 'كل', 'شيء', 'قدير',
        'الذي', 'خلق', 'الموت',
      ];

      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: ayah2Target,
        spokenWords: cumulativeStream,
        confirmedCount: 0,
      );

      // Ayah 2 must match 3 words ("الذي", "خلق", "الموت") immediately from index 9!
      expect(result.matchedWordsCount, 3);
      expect(result.hasMismatch, false);
      expect(result.isComplete, false);
    });

    test('alignWordsStrictly follows progress when user drops prefix letter (هو instead of وهو) and flags unresolved mismatch', () {
      final targetWords = QuranSpeechService.normalizeArabic('تَبَٰرَكَ ٱلَّذِى بِيَدِهِ ٱلْمُلْكُ وَهُوَ عَلَىٰ كُلِّ شَىْءٍۢ قَدِيرٌ')
          .split(' ')
          .where((w) => w.isNotEmpty)
          .toList();

      // User recited full verse but said "هو" instead of "وهو" at word index 4
      final spokenDroppedWaw = [
        'تبارك', 'الذي', 'بيده', 'الملك', 'هو', 'على', 'كل', 'شيء', 'قدير',
      ];

      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenDroppedWaw,
        confirmedCount: 0,
      );

      // User is followed through the verse (9 words reached), but Ayah is NOT complete due to missing 'و'
      expect(result.matchedWordsCount, 9);
      expect(result.hasUnresolvedMismatch, true);
      expect(result.unresolvedExpectedWord, 'وهو');
      expect(result.unresolvedSpokenWord, 'هو');
      expect(result.isComplete, false);

      // User then self-corrects and recites "وهو على كل شيء قدير"
      final correctedSpeech = [
        'وهو', 'على', 'كل', 'شيء', 'قدير',
      ];
      final correctedResult = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: correctedSpeech,
        confirmedCount: 4,
      );

      expect(correctedResult.matchedWordsCount, 9);
      expect(correctedResult.hasUnresolvedMismatch, false);
      expect(correctedResult.isComplete, true);
    });

    test('alignWordsStrictly catches missing prefix (أخذهم instead of فأخذهم)', () {
      final targetWords = QuranSpeechService.normalizeArabic(
        'فَعَصَوْا رَسُولَ رَبِّهِمْ فَأَخَذَهُمْ أَخْذَةً رَابِيَةً',
      ).split(' ').where((w) => w.isNotEmpty).toList();

      // User recited with missing 'ف' in word 3: "أخذهم" instead of "فأخذهم"
      final spokenMissingFaa = [
        'فعصوا', 'رسول', 'ربهم', 'أخذهم', 'أخذة', 'رابية',
      ];

      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenMissingFaa,
        confirmedCount: 0,
      );

      expect(result.hasMismatch, true);
      expect(result.hasUnresolvedMismatch, true);
      expect(result.unresolvedExpectedWord, 'فاخذهم');
      expect(result.unresolvedSpokenWord, 'أخذهم');
      expect(result.matchedWordsCount, 6);
      expect(result.isComplete, false);
    });

    test('alignWordsStrictly catches omitted opening word (skipping فعصوا directly to رسول ربهم)', () {
      final targetWords = QuranSpeechService.normalizeArabic(
        'فَعَصَوْا رَسُولَ رَبِّهِمْ فَأَخَذَهُمْ أَخْذَةً رَابِيَةً',
      ).split(' ').where((w) => w.isNotEmpty).toList();

      // User skips "فعصوا" and starts at "رسول ربهم"
      final spokenSkippedStart = ['رسول', 'ربهم'];

      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenSkippedStart,
        confirmedCount: 0,
      );

      expect(result.hasMismatch, true);
      expect(result.expectedWord, 'فعصوا');
      expect(result.spokenWord, 'رسول');
      expect(result.matchedWordsCount, 0);
      expect(result.isComplete, false);
    });

    test('alignWordsStrictly catches omitted middle word (إنا لما طغى حملناكم في الجارية skipping الماء)', () {
      final targetWords = QuranSpeechService.normalizeArabic(
        'إِنَّا لَمَّا طَغَى ٱلْمَاءُ حَمَلْنَٰكُمْ فِى ٱلْجَارِيَةِ',
      ).split(' ').where((w) => w.isNotEmpty).toList();

      // Target: ['إنا', 'لما', 'طغى', 'الماء', 'حملناكم', 'في', 'الجارية'] (7 words)
      // User skips "الماء"
      final spokenSkippedMiddle = [
        'إنا', 'لما', 'طغى', 'حملناكم', 'في', 'الجارية',
      ];

      final result = QuranSpeechService.alignWordsStrictly(
        targetWords: targetWords,
        spokenWords: spokenSkippedMiddle,
        confirmedCount: 0,
      );

      expect(result.hasMismatch, true);
      expect(result.expectedWord, 'الماء');
      expect(result.spokenWord, 'حملناكم');
      expect(result.matchedWordsCount, 3); // Stopped at "طغى", does NOT pass over missing word
      expect(result.isComplete, false);
    });
  });
}
