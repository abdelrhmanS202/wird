import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Exact Tarteel Tajweed Color Palette as specified
class TajweedColors {
  // 1. أحمر داكن - إطالة ضرورية (مد لازم - 6 حركات)
  static const Color darkRed = Color(0xFFB71C1C);

  // 2. البرتقالي المحمر - الإطالة الإلزامية (مد واجب متصل - 4 إلى 5 حركات)
  static const Color redOrange = Color(0xFFD84315);

  // 3. البرتقالي الفاتح - التمديد المسموح به (مد عارض للسكون)
  static const Color lightOrange = Color(0xFFF57C00);

  // 4. الأصفر - إطالة طبيعية (مد طبيعي - حركتان)
  static const Color gold = Color(0xFFC09000);

  // 5. الأخضر – التأويل والغنة (النون والميم المشددتان، الإخفاء، الإقلاب)
  static const Color green = Color(0xFF2E7D32);

  // 6. أزرق فاتح - صدى الصوت (قلقلة: ق ط ب ج د ساكنة)
  static const Color lightBlue = Color(0xFF0288D1);

  // 7. الأزرق الداكن - النطق المفخم (الراء المفخمة، خ ص ض غ ط ق ظ)
  static const Color darkBlue = Color(0xFF1565C0);

  // 8. رمادي - حروف صامتة تسقط وصلاً (همزة الوصل، اللام الشمسية، الألف الفارقة)
  static const Color gray = Color(0xFF78909C);
}

class TajweedRuleInfo {
  final String title;
  final Color color;
  final String category;
  final String description;
  final String example;

  const TajweedRuleInfo({
    required this.title,
    required this.color,
    required this.category,
    required this.description,
    required this.example,
  });
}

class _WordSegment {
  String text;
  final Color color;

  _WordSegment({required this.text, required this.color});
}

class TajweedEngine {
  /// The 8 exact Tarteel Tajweed rules displayed in the ℹ️ Info Guide
  static const List<TajweedRuleInfo> tarteelRules = [
    TajweedRuleInfo(
      title: 'أحمر داكن',
      category: 'إطالة ضرورية (مد لازم)',
      color: TajweedColors.darkRed,
      description: 'يشير إلى الحروف التي يجب تطويلها لـ 6 حركات (المد اللازم).',
      example: 'الضَّآلِّينَ • الٓمٓ',
    ),
    TajweedRuleInfo(
      title: 'البرتقالي المحمر',
      category: 'الإطالة الإلزامية (مد واجب متصل)',
      color: TajweedColors.redOrange,
      description: 'يشير إلى الإطالة الإلزامية لـ 4 إلى 5 حركات عند مجيء همزة بعد حرف المد.',
      example: 'السَّمَآءِ • جَآءَ • سُوٓءَ',
    ),
    TajweedRuleInfo(
      title: 'البرتقالي الفاتح',
      category: 'التمديد المسموح به (مد عارض للسكون)',
      color: TajweedColors.lightOrange,
      description: 'يشير إلى التمديد المسموح به (حركتان أو 4 أو 6) عند الوقف في نهاية الآية.',
      example: 'الْعَالَمِينَ • الرَّحِيمِ • نَسْتَعِينُ',
    ),
    TajweedRuleInfo(
      title: 'الأصفر',
      category: 'إطالة طبيعية (مد طبيعي)',
      color: TajweedColors.gold,
      description: 'يشير إلى التمديد الطبيعي لعدد حركتين لحروف المد القياسية.',
      example: 'قَالَ • قِيلَ • يَقُولُ',
    ),
    TajweedRuleInfo(
      title: 'الأخضر',
      category: 'التأويل (الغنة والإخفاء والإقلاب)',
      color: TajweedColors.green,
      description: 'يُبرز حرفي النون والميم عند حملهما صوتاً أنفياً (غنة حركتان) والإخفاء والإقلاب.',
      example: 'مِّن نِّعْمَةٍ • إِنَّ • عَمَّ • مِنۢ بَعْدِ',
    ),
    TajweedRuleInfo(
      title: 'أزرق فاتح',
      category: 'صدى الصوت (القلقلة)',
      color: TajweedColors.lightBlue,
      description: 'يشير إلى حروف القلقلة الخمسة (ق ط ب ج د) عند سكونها مصدِرة صوتاً مرتدّاً خفيفاً.',
      example: 'أَحَدٌ • الْفَلَقِ • يَدْخُلُونَ • تَطْمَئِنُّ',
    ),
    TajweedRuleInfo(
      title: 'الأزرق الداكن',
      category: 'النطق المفخم (الاستعلاء والتفخيم)',
      color: TajweedColors.darkBlue,
      description: 'يسلط الضوء على الحروف المنطوقة بصوت ثقيل كامل: الراء المفخمة وحروف (خص ضغط قظ).',
      example: 'الْحَرَامِ • الْخَالِدِينَ • الصَّالِحَاتِ',
    ),
    TajweedRuleInfo(
      title: 'رمادي',
      category: 'حروف صامتة (تسقط وصلاً)',
      color: TajweedColors.gray,
      description: 'يشير إلى الحروف المكتوبة التي لا تُنطق وصلاً كاللام الشمسية وهمزة الوصل.',
      example: 'ٱلرَّحْمَٰنِ • ٱلشَّمْس • قَالُوا۟',
    ),
  ];

  static const _nonConnectingLeftLetters = {
    'ا', 'أ', 'إ', 'آ', 'ٱ',
    'د', 'ذ', 'ر', 'ز', 'و', 'ؤ',
    'ء', 'ة', 'ى'
  };

  static List<TajweedRuleInfo> get rules => tarteelRules;

  static bool _isDiacritic(int code) {
    return (code >= 0x064B && code <= 0x065F) ||
        (code >= 0x0670 && code <= 0x06DC) ||
        (code >= 0x06DF && code <= 0x06E8) ||
        (code >= 0x06EA && code <= 0x06ED);
  }

  /// Strips KFGQPC-specific U+06ED (small low meem sequential-tanween marker)
  /// which Amiri renders as a detached floating 'م' below the baseline, while
  /// preserving real Iqlab (U+06E2 'ۢ') and Sajdah (U+06E9 '۩').
  static String normalizeUthmaniForAmiri(String text) {
    if (!text.contains('\u06ED')) return text;
    return text.replaceAll('\u06ED', '');
  }

  static int _getClusterEnd(String word, int startIndex) {
    int idx = startIndex;
    while (idx < word.length && _isDiacritic(word.codeUnitAt(idx))) {
      idx++;
    }
    return idx;
  }

  static bool _connectsToLeft(String char) {
    return !_nonConnectingLeftLetters.contains(char);
  }

  static String _extractBaseConsonant(String text, {bool fromEnd = true}) {
    if (text.isEmpty) return '';
    final chars = text.split('');
    final list = fromEnd ? chars.reversed.toList() : chars;

    for (final ch in list) {
      final code = ch.codeUnitAt(0);
      if (_isDiacritic(code)) continue;
      if (code == 0x200D) continue; // Ignore ZWJ
      return ch;
    }
    return '';
  }

  /// Builds Tajweed-colored TextSpans without EVER breaking Arabic cursive connections!
  static List<TextSpan> parseAyah({
    required String text,
    required Color defaultColor,
    required double fontSize,
    double height = 2.3,
    bool isTajweedEnabled = true,
  }) {
    final normalized = normalizeUthmaniForAmiri(text);
    // If Tajweed is disabled: pure, seamless Uthmanic calligraphy!
    if (!isTajweedEnabled) {
      return [
        TextSpan(
          text: normalized,
          style: GoogleFonts.amiri(
            fontSize: fontSize,
            height: height,
            fontWeight: FontWeight.normal,
            color: defaultColor,
          ),
        ),
      ];
    }

    final spans = <TextSpan>[];
    final words = normalized.split(' ');

    for (int w = 0; w < words.length; w++) {
      final word = words[w];
      final wordSpans = _parseWord(word, defaultColor, fontSize, height);
      spans.addAll(wordSpans);

      // Add single space between words
      if (w < words.length - 1) {
        spans.add(
          TextSpan(
            text: ' ',
            style: GoogleFonts.amiri(
              fontSize: fontSize,
              height: height,
              fontWeight: FontWeight.normal,
              color: defaultColor,
            ),
          ),
        );
      }
    }

    return spans;
  }

  /// Returns each word of the Ayah as a separate list of TextSpans with its trailing space attached
  static List<List<TextSpan>> parseAyahWords({
    required String text,
    required Color defaultColor,
    required double fontSize,
    double height = 2.3,
    bool isTajweedEnabled = true,
  }) {
    final words = normalizeUthmaniForAmiri(text).split(' ');
    final List<List<TextSpan>> result = [];

    for (int w = 0; w < words.length; w++) {
      final word = words[w];
      final wordSpans = isTajweedEnabled
          ? _parseWord(word, defaultColor, fontSize, height)
          : [
              TextSpan(
                text: word,
                style: GoogleFonts.amiri(
                  fontSize: fontSize,
                  height: height,
                  fontWeight: FontWeight.normal,
                  color: defaultColor,
                ),
              ),
            ];

      final wordWithTrailingSpace = List<TextSpan>.from(wordSpans);
      if (w < words.length - 1) {
        wordWithTrailingSpace.add(
          TextSpan(
            text: ' ',
            style: GoogleFonts.amiri(
              fontSize: fontSize,
              height: height,
              fontWeight: FontWeight.normal,
              color: defaultColor,
            ),
          ),
        );
      }
      result.add(wordWithTrailingSpace);
    }

    return result;
  }

  static final Map<String, List<TextSpan>> _wordSpanCache = {};

  static List<TextSpan> _parseWord(
    String word,
    Color defaultColor,
    double fontSize,
    double height,
  ) {
    if (word.isEmpty) return [];

    final cacheKey = '$word|${defaultColor.toARGB32()}|$fontSize|$height';
    final cached = _wordSpanCache[cacheKey];
    if (cached != null) return cached;

    final segments = <_WordSegment>[];
    final length = word.length;
    int i = 0;

    const qalqalahLetters = ['ق', 'ط', 'ب', 'ج', 'د'];
    const tafkheemLetters = ['خ', 'ص', 'ض', 'غ', 'ط', 'ق', 'ظ'];

    while (i < length) {
      final char = word[i];

      // 1. Solar Lam (اللام الشمسية) — MUST run BEFORE standalone Hamzat Wasl (ٱ)
      // Checks the immediate next cluster after 'ل' for Shaddah (ّ), never the whole word.
      if ((char == 'ا' || char == 'ٱ' || char == '\u0671') &&
          i + 1 < length &&
          word[i + 1] == 'ل') {
        final lamEnd = _getClusterEnd(word, i + 2);
        if (lamEnd < length) {
          final afterLamEnd = _getClusterEnd(word, lamEnd + 1);
          final afterLamCluster = word.substring(lamEnd, afterLamEnd);
          if (afterLamCluster.contains('ّ')) {
            final hamzaColor = (char == 'ٱ' || char == '\u0671')
                ? TajweedColors.gray
                : defaultColor;
            segments.add(_WordSegment(text: char, color: hamzaColor));
            segments.add(_WordSegment(text: word.substring(i + 1, lamEnd), color: TajweedColors.gray));
            i = lamEnd;
            continue;
          }
        }
      }

      // 2. Silent Hamzat Wasl (ٱ)
      if (char == 'ٱ' || char == '\u0671') {
        final end = _getClusterEnd(word, i + 1);
        segments.add(_WordSegment(text: word.substring(i, end), color: TajweedColors.gray));
        i = end;
        continue;
      }

      // 3. Madd (ضروري أحمر داكن / واجب برتقالي محمر)
      // Inspects the immediate next cluster after the Madd (e.g. السَّمَآءِ -> Wajib, ٱلضَّآلِّينَ -> Lazim)
      if (char == 'آ' || char == '\u0653' || (i + 1 < length && word[i + 1] == '\u0653')) {
        final maddLength = (char == '\u0653')
            ? 1
            : (i + 1 < length && word[i + 1] == '\u0653' ? 2 : 1);
        final end = _getClusterEnd(word, i + maddLength);
        final maddString = word.substring(i, end);
        bool isLazim = false;
        if (end < length) {
          final nextClusterEnd = _getClusterEnd(word, end + 1);
          final nextCluster = word.substring(end, nextClusterEnd);
          isLazim = nextCluster.contains('ّ') ||
              nextCluster.contains('ْ') ||
              nextCluster.contains('ۡ');
        }
        // Muqatta'at letters carrying madd (e.g. الٓمٓ) are Madd Lazim Harfi
        if (!isLazim && !const {'ا', 'و', 'ي', 'ى', 'آ', '\u0670', '\u0653'}.contains(char)) {
          isLazim = true;
        }
        segments.add(
          _WordSegment(
            text: maddString,
            color: isLazim ? TajweedColors.darkRed : TajweedColors.redOrange,
          ),
        );
        i = end;
        continue;
      }

      // 4. Ghunna (نّ or مّ or small meem ۢ)
      if ((char == 'ن' || char == 'م') && i + 1 < length && word[i + 1] == 'ّ') {
        final end = _getClusterEnd(word, i + 2);
        segments.add(_WordSegment(text: word.substring(i, end), color: TajweedColors.green));
        i = end;
        continue;
      }
      if (char == 'ۢ' || char == 'ۭ' || char == '\u06E2' || char == '\u06ED') {
        final end = _getClusterEnd(word, i + 1);
        segments.add(_WordSegment(text: word.substring(i, end), color: TajweedColors.green));
        i = end;
        continue;
      }

      // 5. Silent Alif with round zero (۟)
      if (char == '۟' || (char == 'ا' && i + 1 < length && word[i + 1] == '۟')) {
        final sLength = char == '۟' ? 1 : 2;
        final end = _getClusterEnd(word, i + sLength);
        segments.add(_WordSegment(text: word.substring(i, end), color: TajweedColors.gray));
        i = end;
        continue;
      }

      // 6. Qalqalah (ق، ط، ب، ج، د) when sakin (with ْ / ۡ) or at word end (even with trailing diacritics)
      if (qalqalahLetters.contains(char)) {
        final end = _getClusterEnd(word, i + 1);
        final cluster = word.substring(i, end);
        final isSakin = cluster.contains('ْ') || cluster.contains('ۡ') || end == length;
        if (isSakin) {
          segments.add(_WordSegment(text: cluster, color: TajweedColors.lightBlue));
          i = end;
          continue;
        }
      }

      // 7. Tafkheem (خ ص ض غ ط ق ظ or heavy ر)
      if (tafkheemLetters.contains(char)) {
        final end = _getClusterEnd(word, i + 1);
        segments.add(_WordSegment(text: word.substring(i, end), color: TajweedColors.darkBlue));
        i = end;
        continue;
      }
      if (char == 'ر') {
        final end = _getClusterEnd(word, i + 1);
        final cluster = word.substring(i, end);
        final isHeavyFathaOrDamma = cluster.contains('\u064E') ||
            cluster.contains('\u064B') ||
            cluster.contains('\u064F') ||
            cluster.contains('\u064C');
        final isSakinRa = cluster.contains('ْ') || cluster.contains('ۡ');
        bool isHeavySakin = false;
        if (isSakinRa && segments.isNotEmpty) {
          final prevText = segments.last.text;
          final prevHasFathaOrDamma = prevText.contains('\u064E') || prevText.contains('\u064F');
          final prevHasKasra = prevText.contains('\u0650');
          isHeavySakin = prevHasFathaOrDamma && !prevHasKasra;
        }
        if (isHeavyFathaOrDamma || isHeavySakin) {
          segments.add(_WordSegment(text: cluster, color: TajweedColors.darkBlue));
          i = end;
          continue;
        }
      }

      // Default consonant or harakah + all its trailing combining marks
      final end = _getClusterEnd(word, i + 1);
      segments.add(_WordSegment(text: word.substring(i, end), color: defaultColor));
      i = end;
    }

    // Merge adjacent segments with identical color to minimize spans
    final merged = <_WordSegment>[];
    for (final seg in segments) {
      if (merged.isNotEmpty && merged.last.color == seg.color) {
        merged.last.text += seg.text;
      } else {
        merged.add(_WordSegment(text: seg.text, color: seg.color));
      }
    }

    // Apply ZERO-WIDTH JOINER (\u200D) between connected segments!
    // This strictly preserves Arabic cursive joining and prevents HarfBuzz from breaking letters!
    const zwj = '\u200D';
    for (int k = 0; k < merged.length - 1; k++) {
      final currentSeg = merged[k];
      final nextSeg = merged[k + 1];

      final lastLetter = _extractBaseConsonant(currentSeg.text, fromEnd: true);
      final firstLetter = _extractBaseConsonant(nextSeg.text, fromEnd: false);

      if (lastLetter.isNotEmpty && _connectsToLeft(lastLetter) && firstLetter.isNotEmpty) {
        // Append ZWJ to current segment so it stays in initial/medial cursive form
        currentSeg.text += zwj;
        // Prepend ZWJ to next segment so it connects from the right
        nextSeg.text = zwj + nextSeg.text;
      }
    }

    // Return unified TextSpans with identical font style
    final spans = merged.map((seg) {
      return TextSpan(
        text: seg.text,
        style: GoogleFonts.amiri(
          fontSize: fontSize,
          height: height,
          fontWeight: FontWeight.normal,
          color: seg.color,
        ),
      );
    }).toList();

    if (_wordSpanCache.length >= 3000) {
      final evictKeys = _wordSpanCache.keys.take(500).toList();
      for (final k in evictKeys) {
        _wordSpanCache.remove(k);
      }
    }
    _wordSpanCache[cacheKey] = spans;
    return spans;
  }
}
