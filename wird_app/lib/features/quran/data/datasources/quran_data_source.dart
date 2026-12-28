import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import '../../../hifz/presentation/services/quran_speech_service.dart';
import '../models/quran_models.dart';

class QuranDataSource {
  // All 114 Surahs with starting pages and counts according to the Medina Mushaf
  static const List<SurahInfo> surahs = [
    SurahInfo(number: 1, name: 'الفاتحة', revelationType: 'مكية', ayahCount: 7, startPage: 1),
    SurahInfo(number: 2, name: 'البقرة', revelationType: 'مدنية', ayahCount: 286, startPage: 2),
    SurahInfo(number: 3, name: 'آل عمران', revelationType: 'مدنية', ayahCount: 200, startPage: 50),
    SurahInfo(number: 4, name: 'النساء', revelationType: 'مدنية', ayahCount: 176, startPage: 77),
    SurahInfo(number: 5, name: 'المائدة', revelationType: 'مدنية', ayahCount: 120, startPage: 106),
    SurahInfo(number: 6, name: 'الأنعام', revelationType: 'مكية', ayahCount: 165, startPage: 128),
    SurahInfo(number: 7, name: 'الأعراف', revelationType: 'مكية', ayahCount: 206, startPage: 151),
    SurahInfo(number: 8, name: 'الأنفال', revelationType: 'مدنية', ayahCount: 75, startPage: 177),
    SurahInfo(number: 9, name: 'التوبة', revelationType: 'مدنية', ayahCount: 129, startPage: 187),
    SurahInfo(number: 10, name: 'يونس', revelationType: 'مكية', ayahCount: 109, startPage: 208),
    SurahInfo(number: 11, name: 'هود', revelationType: 'مكية', ayahCount: 123, startPage: 221),
    SurahInfo(number: 12, name: 'يوسف', revelationType: 'مكية', ayahCount: 111, startPage: 235),
    SurahInfo(number: 13, name: 'الرعد', revelationType: 'مدنية', ayahCount: 43, startPage: 249),
    SurahInfo(number: 14, name: 'إبراهيم', revelationType: 'مكية', ayahCount: 52, startPage: 255),
    SurahInfo(number: 15, name: 'الحجر', revelationType: 'مكية', ayahCount: 99, startPage: 262),
    SurahInfo(number: 16, name: 'النحل', revelationType: 'مكية', ayahCount: 128, startPage: 267),
    SurahInfo(number: 17, name: 'الإسراء', revelationType: 'مكية', ayahCount: 111, startPage: 282),
    SurahInfo(number: 18, name: 'الكهف', revelationType: 'مكية', ayahCount: 110, startPage: 293),
    SurahInfo(number: 19, name: 'مريم', revelationType: 'مكية', ayahCount: 98, startPage: 305),
    SurahInfo(number: 20, name: 'طه', revelationType: 'مكية', ayahCount: 135, startPage: 312),
    SurahInfo(number: 21, name: 'الأنبياء', revelationType: 'مكية', ayahCount: 112, startPage: 322),
    SurahInfo(number: 22, name: 'الحج', revelationType: 'مدنية', ayahCount: 78, startPage: 332),
    SurahInfo(number: 23, name: 'المؤمنون', revelationType: 'مكية', ayahCount: 118, startPage: 342),
    SurahInfo(number: 24, name: 'النور', revelationType: 'مدنية', ayahCount: 64, startPage: 350),
    SurahInfo(number: 25, name: 'الفرقان', revelationType: 'مكية', ayahCount: 77, startPage: 359),
    SurahInfo(number: 26, name: 'الشعراء', revelationType: 'مكية', ayahCount: 227, startPage: 367),
    SurahInfo(number: 27, name: 'النمل', revelationType: 'مكية', ayahCount: 93, startPage: 377),
    SurahInfo(number: 28, name: 'القصص', revelationType: 'مكية', ayahCount: 88, startPage: 385),
    SurahInfo(number: 29, name: 'العنكبوت', revelationType: 'مكية', ayahCount: 69, startPage: 396),
    SurahInfo(number: 30, name: 'الروم', revelationType: 'مكية', ayahCount: 60, startPage: 404),
    SurahInfo(number: 31, name: 'لقمان', revelationType: 'مكية', ayahCount: 34, startPage: 411),
    SurahInfo(number: 32, name: 'السجدة', revelationType: 'مكية', ayahCount: 30, startPage: 415),
    SurahInfo(number: 33, name: 'الأحزاب', revelationType: 'مدنية', ayahCount: 73, startPage: 418),
    SurahInfo(number: 34, name: 'سبأ', revelationType: 'مكية', ayahCount: 54, startPage: 428),
    SurahInfo(number: 35, name: 'فاطر', revelationType: 'مكية', ayahCount: 45, startPage: 434),
    SurahInfo(number: 36, name: 'يس', revelationType: 'مكية', ayahCount: 83, startPage: 440),
    SurahInfo(number: 37, name: 'الصافات', revelationType: 'مكية', ayahCount: 182, startPage: 446),
    SurahInfo(number: 38, name: 'ص', revelationType: 'مكية', ayahCount: 88, startPage: 453),
    SurahInfo(number: 39, name: 'الزمر', revelationType: 'مكية', ayahCount: 75, startPage: 458),
    SurahInfo(number: 40, name: 'غافر', revelationType: 'مكية', ayahCount: 85, startPage: 467),
    SurahInfo(number: 41, name: 'فصلت', revelationType: 'مكية', ayahCount: 54, startPage: 477),
    SurahInfo(number: 42, name: 'الشورى', revelationType: 'مكية', ayahCount: 53, startPage: 483),
    SurahInfo(number: 43, name: 'الزخرف', revelationType: 'مكية', ayahCount: 89, startPage: 489),
    SurahInfo(number: 44, name: 'الدخان', revelationType: 'مكية', ayahCount: 59, startPage: 496),
    SurahInfo(number: 45, name: 'الجاثية', revelationType: 'مكية', ayahCount: 37, startPage: 499),
    SurahInfo(number: 46, name: 'الأحقاف', revelationType: 'مكية', ayahCount: 35, startPage: 502),
    SurahInfo(number: 47, name: 'محمد', revelationType: 'مدنية', ayahCount: 38, startPage: 507),
    SurahInfo(number: 48, name: 'الفتح', revelationType: 'مدنية', ayahCount: 29, startPage: 511),
    SurahInfo(number: 49, name: 'الحجرات', revelationType: 'مدنية', ayahCount: 18, startPage: 515),
    SurahInfo(number: 50, name: 'ق', revelationType: 'مكية', ayahCount: 45, startPage: 518),
    SurahInfo(number: 51, name: 'الذاريات', revelationType: 'مكية', ayahCount: 60, startPage: 520),
    SurahInfo(number: 52, name: 'الطور', revelationType: 'مكية', ayahCount: 49, startPage: 523),
    SurahInfo(number: 53, name: 'النجم', revelationType: 'مكية', ayahCount: 62, startPage: 526),
    SurahInfo(number: 54, name: 'القمر', revelationType: 'مكية', ayahCount: 55, startPage: 528),
    SurahInfo(number: 55, name: 'الرحمن', revelationType: 'مدنية', ayahCount: 78, startPage: 531),
    SurahInfo(number: 56, name: 'الواقعة', revelationType: 'مكية', ayahCount: 96, startPage: 534),
    SurahInfo(number: 57, name: 'الحديد', revelationType: 'مدنية', ayahCount: 29, startPage: 537),
    SurahInfo(number: 58, name: 'المجادلة', revelationType: 'مدنية', ayahCount: 22, startPage: 542),
    SurahInfo(number: 59, name: 'الحشر', revelationType: 'مدنية', ayahCount: 24, startPage: 545),
    SurahInfo(number: 60, name: 'الممتحنة', revelationType: 'مدنية', ayahCount: 13, startPage: 549),
    SurahInfo(number: 61, name: 'الصف', revelationType: 'مدنية', ayahCount: 14, startPage: 551),
    SurahInfo(number: 62, name: 'الجمعة', revelationType: 'مدنية', ayahCount: 11, startPage: 553),
    SurahInfo(number: 63, name: 'المنافقون', revelationType: 'مدنية', ayahCount: 11, startPage: 554),
    SurahInfo(number: 64, name: 'التغابن', revelationType: 'مدنية', ayahCount: 18, startPage: 556),
    SurahInfo(number: 65, name: 'الطلاق', revelationType: 'مدنية', ayahCount: 12, startPage: 558),
    SurahInfo(number: 66, name: 'التحريم', revelationType: 'مدنية', ayahCount: 12, startPage: 560),
    SurahInfo(number: 67, name: 'الملك', revelationType: 'مكية', ayahCount: 30, startPage: 562),
    SurahInfo(number: 68, name: 'القلم', revelationType: 'مكية', ayahCount: 52, startPage: 564),
    SurahInfo(number: 69, name: 'الحاقة', revelationType: 'مكية', ayahCount: 52, startPage: 566),
    SurahInfo(number: 70, name: 'المعارج', revelationType: 'مكية', ayahCount: 44, startPage: 568),
    SurahInfo(number: 71, name: 'نوح', revelationType: 'مكية', ayahCount: 28, startPage: 570),
    SurahInfo(number: 72, name: 'الجن', revelationType: 'مكية', ayahCount: 28, startPage: 572),
    SurahInfo(number: 73, name: 'المزمل', revelationType: 'مكية', ayahCount: 20, startPage: 574),
    SurahInfo(number: 74, name: 'المدثر', revelationType: 'مكية', ayahCount: 56, startPage: 575),
    SurahInfo(number: 75, name: 'القيامة', revelationType: 'مكية', ayahCount: 40, startPage: 577),
    SurahInfo(number: 76, name: 'الإنسان', revelationType: 'مدنية', ayahCount: 31, startPage: 578),
    SurahInfo(number: 77, name: 'المرسلات', revelationType: 'مكية', ayahCount: 50, startPage: 580),
    SurahInfo(number: 78, name: 'النبأ', revelationType: 'مكية', ayahCount: 40, startPage: 582),
    SurahInfo(number: 79, name: 'النازعات', revelationType: 'مكية', ayahCount: 46, startPage: 583),
    SurahInfo(number: 80, name: 'عبس', revelationType: 'مكية', ayahCount: 42, startPage: 585),
    SurahInfo(number: 81, name: 'التكوير', revelationType: 'مكية', ayahCount: 29, startPage: 586),
    SurahInfo(number: 82, name: 'الانفطار', revelationType: 'مكية', ayahCount: 19, startPage: 587),
    SurahInfo(number: 83, name: 'المطففين', revelationType: 'مكية', ayahCount: 36, startPage: 587),
    SurahInfo(number: 84, name: 'الانشقاق', revelationType: 'مكية', ayahCount: 25, startPage: 589),
    SurahInfo(number: 85, name: 'البروج', revelationType: 'مكية', ayahCount: 22, startPage: 590),
    SurahInfo(number: 86, name: 'الطارق', revelationType: 'مكية', ayahCount: 17, startPage: 591),
    SurahInfo(number: 87, name: 'الأعلى', revelationType: 'مكية', ayahCount: 19, startPage: 591),
    SurahInfo(number: 88, name: 'الغاشية', revelationType: 'مكية', ayahCount: 26, startPage: 592),
    SurahInfo(number: 89, name: 'الفجر', revelationType: 'مكية', ayahCount: 30, startPage: 593),
    SurahInfo(number: 90, name: 'البلد', revelationType: 'مكية', ayahCount: 20, startPage: 594),
    SurahInfo(number: 91, name: 'الشمس', revelationType: 'مكية', ayahCount: 15, startPage: 595),
    SurahInfo(number: 92, name: 'الليل', revelationType: 'مكية', ayahCount: 21, startPage: 595),
    SurahInfo(number: 93, name: 'الضحى', revelationType: 'مكية', ayahCount: 11, startPage: 596),
    SurahInfo(number: 94, name: 'الشرح', revelationType: 'مكية', ayahCount: 8, startPage: 596),
    SurahInfo(number: 95, name: 'التين', revelationType: 'مكية', ayahCount: 8, startPage: 597),
    SurahInfo(number: 96, name: 'العلق', revelationType: 'مكية', ayahCount: 19, startPage: 597),
    SurahInfo(number: 97, name: 'القدر', revelationType: 'مكية', ayahCount: 5, startPage: 598),
    SurahInfo(number: 98, name: 'البينة', revelationType: 'مدنية', ayahCount: 8, startPage: 598),
    SurahInfo(number: 99, name: 'الزلزلة', revelationType: 'مدنية', ayahCount: 8, startPage: 599),
    SurahInfo(number: 100, name: 'العاديات', revelationType: 'مكية', ayahCount: 11, startPage: 599),
    SurahInfo(number: 101, name: 'القارعة', revelationType: 'مكية', ayahCount: 11, startPage: 600),
    SurahInfo(number: 102, name: 'التكاثر', revelationType: 'مكية', ayahCount: 8, startPage: 600),
    SurahInfo(number: 103, name: 'العصر', revelationType: 'مكية', ayahCount: 3, startPage: 601),
    SurahInfo(number: 104, name: 'الهمزة', revelationType: 'مكية', ayahCount: 9, startPage: 601),
    SurahInfo(number: 105, name: 'الفيل', revelationType: 'مكية', ayahCount: 5, startPage: 601),
    SurahInfo(number: 106, name: 'قريش', revelationType: 'مكية', ayahCount: 4, startPage: 602),
    SurahInfo(number: 107, name: 'الماعون', revelationType: 'مكية', ayahCount: 7, startPage: 602),
    SurahInfo(number: 108, name: 'الكوثر', revelationType: 'مكية', ayahCount: 3, startPage: 602),
    SurahInfo(number: 109, name: 'الكافرون', revelationType: 'مكية', ayahCount: 6, startPage: 603),
    SurahInfo(number: 110, name: 'النصر', revelationType: 'مدنية', ayahCount: 3, startPage: 603),
    SurahInfo(number: 111, name: 'المسد', revelationType: 'مكية', ayahCount: 5, startPage: 603),
    SurahInfo(number: 112, name: 'الإخلاص', revelationType: 'مكية', ayahCount: 4, startPage: 604),
    SurahInfo(number: 113, name: 'الفلق', revelationType: 'مكية', ayahCount: 5, startPage: 604),
    SurahInfo(number: 114, name: 'الناس', revelationType: 'مكية', ayahCount: 6, startPage: 604),
  ];

  static final Map<int, List<AyahItem>> _pagesCache = {};
  static final Map<int, Map<int, AyahItem>> _surahAyahIndex = {};
  static bool _isLoaded = false;
  static Future<void>? _loadFuture;

  static bool get isLoaded => _isLoaded;

  /// Loads the entire authentic Quran dataset for all 604 pages into memory.
  /// Concurrent callers await the same in-flight future so caches/indices are never poisoned.
  static Future<void> loadQuranData() {
    if (_isLoaded) return Future.value();
    if (_loadFuture != null) return _loadFuture!;

    final future = () async {
      try {
        String? jsonStr;
        try {
          jsonStr = await rootBundle.loadString('assets/data/quran_pages.json');
        } catch (_) {
          final file = File('assets/data/quran_pages.json');
          if (file.existsSync()) {
            jsonStr = await file.readAsString();
          }
        }

        if (jsonStr != null && jsonStr.isNotEmpty) {
          final parsedPages = await compute(_parseQuranJsonInIsolate, jsonStr);
          _pagesCache.addAll(parsedPages);

          for (final entry in parsedPages.entries) {
            final pageNum = entry.key;
            final list = entry.value;
            for (final ayah in list) {
              final sNum = ayah.surahNumber ?? getSurahForPage(pageNum).number;
              _surahAyahIndex.putIfAbsent(sNum, () => {})[ayah.numberInSurah] = ayah;
            }
          }
          _isLoaded = true;
          _searchIndex = null;
        }
      } catch (_) {}
    }();

    _loadFuture = future;
    future.whenComplete(() {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    });
    return future;
  }

  static SurahInfo getSurahForPage(int page) {
    if (_pagesCache.containsKey(page) && _pagesCache[page]!.isNotEmpty) {
      final firstAyah = _pagesCache[page]!.first;
      if (firstAyah.surahNumber != null) {
        return surahs.firstWhere(
          (s) => s.number == firstAyah.surahNumber,
          orElse: () => surahs[0],
        );
      }
    }
    for (int i = surahs.length - 1; i >= 0; i--) {
      if (page >= surahs[i].startPage) {
        return surahs[i];
      }
    }
    return surahs[0];
  }

  static List<SurahInfo> getSurahsStartingOnPage(int page) {
    return surahs.where((s) => s.startPage == page).toList();
  }

  static const List<int> juzStartPages = [
    1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
    201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
    402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
  ];

  static int getStartPageForJuz(int juz) {
    return juzStartPages[(juz - 1).clamp(0, 29)];
  }

  static int getJuzForPage(int page) {
    if (_pagesCache.containsKey(page) && _pagesCache[page]!.isNotEmpty) {
      return _pagesCache[page]!.first.juz;
    }
    return ((page - 1) ~/ 20 + 1).clamp(1, 30);
  }

  /// Retrieves a specific Ayah by Surah number and Ayah number within that Surah with O(1) indexed lookup
  static AyahItem? getAyah(int surahNumber, int ayahNumber) {
    final indexed = _surahAyahIndex[surahNumber]?[ayahNumber];
    if (indexed != null) return indexed;

    // Inspect start page of this Surah if not yet loaded in cache
    if (surahNumber >= 1 && surahNumber <= surahs.length) {
      final startPage = surahs[surahNumber - 1].startPage;
      final pageAyahs = getAyahsForPage(startPage);
      for (final ayah in pageAyahs) {
        final sNum = ayah.surahNumber ?? surahNumber;
        _surahAyahIndex.putIfAbsent(sNum, () => {})[ayah.numberInSurah] = ayah;
      }
      final afterLoad = _surahAyahIndex[surahNumber]?[ayahNumber];
      if (afterLoad != null) return afterLoad;
    }

    for (final pageList in _pagesCache.values) {
      for (final ayah in pageList) {
        if (ayah.surahNumber == surahNumber && ayah.numberInSurah == ayahNumber) {
          _surahAyahIndex.putIfAbsent(surahNumber, () => {})[ayahNumber] = ayah;
          return ayah;
        }
      }
    }
    return null;
  }

  /// Retrieves an ordered list of Ayahs for a given range within a Surah
  static List<AyahItem> getAyahsRange(int surahNumber, int startAyah, int endAyah) {
    final List<AyahItem> results = [];
    for (int a = startAyah; a <= endAyah; a++) {
      final item = getAyah(surahNumber, a);
      if (item != null) {
        results.add(item);
      }
    }
    return results;
  }

  /// Calculates the Mushaf page number for a given Surah and Ayah number
  static int getPageForSurahAndAyah(int surahNumber, int ayahNumber) {
    final ayah = getAyah(surahNumber, ayahNumber);
    if (ayah != null && ayah.page > 0) {
      return ayah.page;
    }
    if (surahNumber >= 1 && surahNumber <= surahs.length) {
      return surahs[surahNumber - 1].startPage;
    }
    return 1;
  }

  /// Authentic Ayahs with full Tashkeel, Tajweed symbols, and Tafsir Al-Muyassar
  static List<AyahItem> getAyahsForPage(int page) {
    if (_pagesCache.containsKey(page)) {
      return _pagesCache[page]!;
    }
    if (!_isLoaded && _loadFuture == null) {
      loadQuranData();
    }
    // Never cache placeholder fallback ayahs into _surahAyahIndex
    return _getFallbackAyahs(page);
  }

  static List<AyahItem> _getFallbackAyahs(int page) {
    if (page == 1) {
      return const [
        AyahItem(
          number: 1,
          numberInSurah: 1,
          surahNumber: 1,
          text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'أبدأ قراءتي مستعيناً باسم الله، المنفرد بالألوهية والربوبية، ذو الرحمة الواسعة بجميع خلقه، والرحيم بالمؤمنين.',
        ),
        AyahItem(
          number: 2,
          numberInSurah: 2,
          surahNumber: 1,
          text: 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'الثناء الكامل المطلق لله وحده بجميع صفات كماله، رب الخلائق ومالكهم ومدبر أمورهم ومربيهم بنعمه.',
        ),
        AyahItem(
          number: 3,
          numberInSurah: 3,
          surahNumber: 1,
          text: 'ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'الرحمن الذي وسعت رحمته كل شيء، والرحيم بعباده المؤمنين في الدنيا والآخرة.',
        ),
        AyahItem(
          number: 4,
          numberInSurah: 4,
          surahNumber: 1,
          text: 'مَٰلِكِ يَوْمِ ٱلدِّينِ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'المالك المتصرف المطلق في يوم الجزاء والحساب وهو يوم القيامة حيث لا يملك أحد شيئاً إلا بإذنه.',
        ),
        AyahItem(
          number: 5,
          numberInSurah: 5,
          surahNumber: 1,
          text: 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'نخصك وحدك بالعبادة والطاعة والخضوع، ونستعين بك وحدك في جميع شؤوننا وأحوالنا.',
        ),
        AyahItem(
          number: 6,
          numberInSurah: 6,
          surahNumber: 1,
          text: 'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'دلنا وأرشدنا ووفقنا وثبتنا على الطريق المستقيم الواضح الذي لا اعوجاج فيه وهو دين الإسلام.',
        ),
        AyahItem(
          number: 7,
          numberInSurah: 7,
          surahNumber: 1,
          text: 'صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
          page: 1,
          juz: 1,
          surahName: 'الفاتحة',
          tafsir: 'طريق الذين مننت عليهم من النبيين والصديقين والشهداء والصالحين، غير طريق المغضوب عليهم (اليهود ومن شابههم)، ولا طريق الضالين (النصارى ومن تبعهم).',
        ),
      ];
    } else if (page == 2) {
      return const [
        AyahItem(
          number: 8,
          numberInSurah: 1,
          surahNumber: 2,
          text: 'الٓمٓ',
          page: 2,
          juz: 1,
          surahName: 'البقرة',
          tafsir: 'حروف مقطعة افتتحت بها السورة للإعجاز والتحدي، تشير إلى أن القرآن مؤلف من نفس الحروف التي ينطق بها العرب ومع ذلك عجزوا عن الإتيان بمثله.',
        ),
        AyahItem(
          number: 9,
          numberInSurah: 2,
          surahNumber: 2,
          text: 'ذَٰلِكَ ٱلْكِتَٰبُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى لِّلْمُتَّقِينَ',
          page: 2,
          juz: 1,
          surahName: 'البقرة',
          tafsir: 'هذا القرآن العظيم لا شك في صدقه وأنه تنزيل من عند الله الحق، نزل هداية وإرشاداً للمتقين الذين يخافون عذاب الله.',
        ),
        AyahItem(
          number: 10,
          numberInSurah: 3,
          surahNumber: 2,
          text: 'ٱلَّذِينَ يُؤْمِنُونَ بِٱلْغَيْبِ وَيُقِيمُونَ ٱلصَّلَوٰةَ وَمِمَّا رَزَقْنَٰهُمْ يُنفِقُونَ',
          page: 2,
          juz: 1,
          surahName: 'البقرة',
          tafsir: 'الذين يصدقون بالغيب مما أخبرهم الله به ورسوله، ويؤدون الصلاة تامة بأركانها، وينفقون في سبيل الله.',
        ),
        AyahItem(
          number: 11,
          numberInSurah: 4,
          surahNumber: 2,
          text: 'وَٱلَّذِينَ يُؤْمِنُونَ بِمَآ أُنزِلَ إِلَيْكَ وَمَآ أُنزِلَ مِن قَبْلِكَ وَبِٱلْـَٔاخِرَةِ هُمْ يُوقِنُونَ',
          page: 2,
          juz: 1,
          surahName: 'البقرة',
          tafsir: 'ويصدقون بما أنزل الله إليك من القرآن وبما أنزل على الرسل قبلك، ويوقنون بالدار الآخرة والبعث والجزاء.',
        ),
        AyahItem(
          number: 12,
          numberInSurah: 5,
          surahNumber: 2,
          text: 'أُو۟لَٰٓئِكَ عَلَىٰ هُدًى مِّن رَّبِّهِمْ ۖ وَأُو۟لَٰٓئِكَ هُمُ ٱلْمُفْلِحُونَ',
          page: 2,
          juz: 1,
          surahName: 'البقرة',
          tafsir: 'أولئك المتصفون بهذه الصفات الكريمة على نور وبصيرة وهدى من ربهم، وهم الفائزون بالجنة والنجاة من النار.',
        ),
      ];
    } else {
      final surah = getSurahForPage(page);
      final juz = getJuzForPage(page);
      return [
        AyahItem(
          number: page * 10,
          numberInSurah: 1,
          surahNumber: surah.number,
          text: 'وَإِذَا قُرِئَ ٱلْقُرْءَانُ فَٱسْتَمِعُوا۟ لَهُۥ وَأَنصِتُوا۟ لَعَلَّكُمْ تُرْحَمُونَ',
          page: page,
          juz: juz,
          surahName: surah.name,
          tafsir: 'إذا تلي عليكم كتاب الله فاستمعوا إليه بآذانكم وأنصتوا بقلوبكم متدبرين آياته ليرحمكم الله وتفوزوا برضوانه وجناته.',
        ),
      ];
    }
  }

  // -------------------------------------------------------------
  // Fast Full-Quran Voice Search Index (Tarteel Style)
  // -------------------------------------------------------------
  static List<NormalizedAyahEntry>? _searchIndex;
  static Future<List<NormalizedAyahEntry>>? _searchIndexFuture;

  /// Builds the full-Quran search index in a background isolate via compute()
  /// so the UI thread never freezes.
  static Future<List<NormalizedAyahEntry>> ensureSearchIndexLoaded() {
    if (_searchIndex != null && _searchIndex!.isNotEmpty) {
      return Future.value(_searchIndex!);
    }
    if (_searchIndexFuture != null) {
      return _searchIndexFuture!;
    }
    final future = () async {
      await loadQuranData();
      if (!_isLoaded) return <NormalizedAyahEntry>[];
      final allAyahs = <AyahItem>[];
      for (int p = 1; p <= 604; p++) {
        allAyahs.addAll(getAyahsForPage(p));
      }
      final built = await compute(_buildSearchIndexInIsolate, allAyahs);
      _searchIndex = built;
      return built;
    }();
    _searchIndexFuture = future;
    future.whenComplete(() {
      if (identical(_searchIndexFuture, future)) {
        _searchIndexFuture = null;
      }
    });
    return future;
  }

  static List<NormalizedAyahEntry> get searchIndex {
    if (_searchIndex != null && _searchIndex!.isNotEmpty) return _searchIndex!;
    final List<NormalizedAyahEntry> index = [];
    for (int p = 1; p <= 604; p++) {
      final ayahs = getAyahsForPage(p);
      for (final ayah in ayahs) {
        final norm = QuranSpeechService.normalizeArabic(ayah.text);
        final words = norm.split(' ').where((w) => w.isNotEmpty).toList();
        index.add(NormalizedAyahEntry(
          ayah: ayah,
          normalizedText: norm,
          words: words,
        ));
      }
    }
    _searchIndex = index;
    return index;
  }

  /// Searches the entire Quran (or prioritizes a specific page) for spoken words
  static AyahItem? findAyahBySpokenText(String spokenText, {int? priorityPage}) {
    final normSpoken = QuranSpeechService.normalizeArabic(spokenText);
    if (normSpoken.isEmpty) return null;

    final spokenWords = normSpoken.split(' ').where((w) => w.isNotEmpty).toList();
    if (spokenWords.isEmpty) return null;

    final index = searchIndex;

    // 1. TOP PRIORITY: Exact Multi-word / Substring Match on Current/Nearby Pages
    if (priorityPage != null && priorityPage >= 1 && priorityPage <= 604) {
      final nearbyPages = [priorityPage, if (priorityPage < 604) priorityPage + 1];
      final nearbyEntries = index.where((e) => nearbyPages.contains(e.ayah.page)).toList();

      // A. Check LEADING window of >= 2 words on nearby pages (user starts from beginning of an Ayah)
      if (spokenWords.length >= 2) {
        final maxLead = spokenWords.length > 8 ? 8 : spokenWords.length;
        for (int windowSize = maxLead; windowSize >= 2; windowSize--) {
          final windowStr = spokenWords.sublist(0, windowSize).join(' ');
          for (final entry in nearbyEntries) {
            if (entry.normalizedText.startsWith(windowStr)) {
              return entry.ayah;
            }
          }
          for (final entry in nearbyEntries) {
            if (entry.normalizedText.contains(windowStr)) {
              return entry.ayah;
            }
          }
        }
        // Fallback: trailing window of >= 2 words on nearby pages
        for (int windowSize = spokenWords.length; windowSize >= 2; windowSize--) {
          final windowStr = spokenWords.sublist(spokenWords.length - windowSize).join(' ');
          for (final entry in nearbyEntries) {
            if (entry.normalizedText.contains(windowStr)) {
              return entry.ayah;
            }
          }
        }
      }

      // B. Exact substring match on current/nearby pages
      for (final entry in nearbyEntries) {
        if (entry.normalizedText.contains(normSpoken)) {
          return entry.ayah;
        }
      }
    }

    // 2. QURAN-WIDE SEARCH: Exact Multi-word / Substring Match across Entire Quran
    // If user recited 2 or more words (e.g. "إنا أعطيناك", "قل هو الله", "تبت يدا"),
    // find it globally across the Quran BEFORE falling back to weak fuzzy overlaps on the local page!
    if (spokenWords.length >= 2) {
      final maxLead = spokenWords.length > 8 ? 8 : spokenWords.length;
      for (int windowSize = maxLead; windowSize >= 2; windowSize--) {
        final windowStr = spokenWords.sublist(0, windowSize).join(' ');
        for (final entry in index) {
          if (entry.normalizedText.startsWith(windowStr)) {
            return entry.ayah;
          }
        }
        for (final entry in index) {
          if (entry.normalizedText.contains(windowStr)) {
            return entry.ayah;
          }
        }
      }

      for (int windowSize = spokenWords.length; windowSize >= 2; windowSize--) {
        final windowStr = spokenWords.sublist(spokenWords.length - windowSize).join(' ');
        for (final entry in index) {
          if (entry.normalizedText.contains(windowStr)) {
            return entry.ayah;
          }
        }
      }

      for (final entry in index) {
        if (entry.normalizedText.contains(normSpoken)) {
          return entry.ayah;
        }
      }
    }

    // 3. SINGLE EXACT WORD ON PRIORITY PAGE (Sequential local reading)
    if (priorityPage != null && priorityPage >= 1 && priorityPage <= 604 && spokenWords.length == 1) {
      final nearbyPages = [priorityPage, if (priorityPage < 604) priorityPage + 1];
      final nearbyEntries = index.where((e) => nearbyPages.contains(e.ayah.page)).toList();
      for (final entry in nearbyEntries) {
        if (entry.words.contains(spokenWords.first)) {
          return entry.ayah;
        }
      }
    }

    // 4. FUZZY OVERLAP FALLBACK (Only when no exact multi-word substring match exists anywhere)
    // 4.A Nearby Pages Fuzzy Overlap: requires high confidence (ALL words for <= 2 words, >= 60% for longer)
    if (priorityPage != null && priorityPage >= 1 && priorityPage <= 604) {
      final nearbyPages = [priorityPage, if (priorityPage < 604) priorityPage + 1];
      final nearbyEntries = index.where((e) => nearbyPages.contains(e.ayah.page)).toList();

      AyahItem? bestNearbyAyah;
      int maxNearbyScore = 0;
      for (final entry in nearbyEntries) {
        int matchCount = 0;
        for (final w in spokenWords) {
          if (entry.words.any((ew) => QuranSpeechService.isWordMatch(w, ew))) {
            matchCount++;
          }
        }
        if (matchCount > maxNearbyScore) {
          maxNearbyScore = matchCount;
          bestNearbyAyah = entry.ayah;
        }
      }

      final isHighConfidence = spokenWords.length <= 2
          ? (maxNearbyScore == spokenWords.length && spokenWords.length >= 2)
          : (maxNearbyScore >= (spokenWords.length * 0.6).ceil() && maxNearbyScore >= 2);

      if (bestNearbyAyah != null && isHighConfidence) {
        return bestNearbyAyah;
      }
    }

    // 4.B Quran-wide Fuzzy Overlap: requires high confidence (>= 3 words with >= 60% match)
    if (spokenWords.length >= 3) {
      AyahItem? bestGlobalAyah;
      int maxGlobalScore = 0;
      for (final entry in index) {
        int score = 0;
        for (final sw in spokenWords) {
          if (entry.words.any((ew) => QuranSpeechService.isWordMatch(sw, ew))) {
            score++;
          }
        }
        if (score > maxGlobalScore) {
          maxGlobalScore = score;
          bestGlobalAyah = entry.ayah;
        }
      }

      if (bestGlobalAyah != null && maxGlobalScore >= 3 && maxGlobalScore >= (spokenWords.length * 0.6).floor()) {
        return bestGlobalAyah;
      }
    }

    return null;
  }
}

class NormalizedAyahEntry {
  final AyahItem ayah;
  final String normalizedText;
  final List<String> words;

  const NormalizedAyahEntry({
    required this.ayah,
    required this.normalizedText,
    required this.words,
  });
}

/// Top-level worker to build normalized Quran search index in a background isolate.
List<NormalizedAyahEntry> _buildSearchIndexInIsolate(List<AyahItem> allAyahs) {
  final List<NormalizedAyahEntry> index = [];
  for (final ayah in allAyahs) {
    final norm = QuranSpeechService.normalizeArabic(ayah.text);
    final words = norm.split(' ').where((w) => w.isNotEmpty).toList();
    index.add(NormalizedAyahEntry(
      ayah: ayah,
      normalizedText: norm,
      words: words,
    ));
  }
  return index;
}

/// Top-level parser for compute isolate decoding of 604 Quran pages
Map<int, List<AyahItem>> _parseQuranJsonInIsolate(String jsonStr) {
  final Map<String, dynamic> rawMap = jsonDecode(jsonStr);
  final Map<int, List<AyahItem>> result = {};
  rawMap.forEach((pageStr, ayahsRaw) {
    final pageNum = int.tryParse(pageStr) ?? 1;
    final list = (ayahsRaw as List).map((a) {
      final map = a as Map<String, dynamic>;
      return AyahItem(
        number: map['number'] as int,
        numberInSurah: map['numberInSurah'] as int,
        text: map['text'] as String,
        page: map['page'] as int,
        juz: map['juz'] as int,
        surahName: map['surahName'] as String,
        tafsir: (map['tafsir'] ?? '') as String,
        surahNumber: map['surahNumber'] as int?,
      );
    }).toList();
    result[pageNum] = list;
  });
  return result;
}
