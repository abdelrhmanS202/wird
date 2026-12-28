import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../../data/services/mutashabihat_service.dart';
import '../services/quran_audio_service.dart';
import '../utils/tajweed_engine.dart';
import 'ayah_detail_sheet.dart';
import 'islamic_ayah_marker.dart';

/// Authentic Medina Mushaf Page Widget with sectioned Surah Banners,
/// Tajweed rendering, and Tarteel progressive word-by-word blur revealing.
class TarteelMushafPageView extends StatefulWidget {
  final int pageNumber;
  final bool isDark;
  final double fontSize;
  final double lineSpacing;
  final bool isTajweed;
  final bool showMutashabihat;
  final bool isTarteelBlurMode;
  final ValueChanged<int>? onNavigateToPage;
  final Set<int> revealedAyahsOnPage;
  final Map<int, int> revealedWordsCountPerAyah;
  final int? voiceActiveAyahNumber;
  final bool isRecitationError;
  final bool isVoiceActive;
  final void Function(AyahItem ayah)? onSelectAyahForVoice;
  final Map<int, GlobalKey> ayahKeys;
  final int pageDwellSeconds;
  final int minDwellSecondsPerPage;
  final bool isPageVerified;
  final VoidCallback onScrollToEnd;
  final VoidCallback onScrollFast;
  final void Function(int ayahNumber, int totalWords) onRevealAyah;
  final VoidCallback? onMushafTap;
  final bool isVerticalFlow;

  const TarteelMushafPageView({
    super.key,
    required this.pageNumber,
    required this.isDark,
    required this.fontSize,
    required this.lineSpacing,
    required this.isTajweed,
    this.showMutashabihat = false,
    required this.isTarteelBlurMode,
    this.onNavigateToPage,
    required this.revealedAyahsOnPage,
    required this.revealedWordsCountPerAyah,
    required this.voiceActiveAyahNumber,
    this.isRecitationError = false,
    this.isVoiceActive = false,
    this.onSelectAyahForVoice,
    required this.ayahKeys,
    required this.pageDwellSeconds,
    required this.minDwellSecondsPerPage,
    required this.isPageVerified,
    required this.onScrollToEnd,
    required this.onScrollFast,
    required this.onRevealAyah,
    this.onMushafTap,
    this.isVerticalFlow = false,
  });

  @override
  State<TarteelMushafPageView> createState() => _TarteelMushafPageViewState();
}

class _TarteelMushafPageViewState extends State<TarteelMushafPageView> {
  final List<TapGestureRecognizer> _gestureRecognizers = [];

  void _disposeRecognizers() {
    for (final r in _gestureRecognizers) {
      r.dispose();
    }
    _gestureRecognizers.clear();
  }

  TapGestureRecognizer _createRecognizer(VoidCallback onTap) {
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    _gestureRecognizers.add(recognizer);
    return recognizer;
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  Widget _buildPageFooter() {
    final arabicPage = IslamicAyahMarker.toArabicDigits(widget.pageNumber);
    final lineColor = widget.isDark
        ? AppColors.accent.withValues(alpha: 0.35)
        : AppColors.primary.withValues(alpha: 0.25);
    final textColor = widget.isDark
        ? AppColors.textPrimaryDark
        : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, lineColor],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            decoration: BoxDecoration(
              color: widget.isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : AppColors.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.isDark
                    ? AppColors.accent.withValues(alpha: 0.35)
                    : AppColors.primary.withValues(alpha: 0.22),
                width: 1,
              ),
            ),
            child: Text(
              arabicPage,
              style: GoogleFonts.amiri(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                height: 1.1,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [lineColor, Colors.transparent],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final ayahs = QuranDataSource.getAyahsForPage(widget.pageNumber);
    final defaultTextColor = widget.isDark ? AppColors.textPrimaryDark : const Color(0xFF0E2F20);

    // Group ayahs into sections so a Surah Header Banner is displayed ONLY when a Surah begins
    final List<Widget> pageSections = [];
    final List<AyahItem> currentSurahAyahs = [];
    int? currentSectionSurahNumber;

    void flushCurrentSection() {
      if (currentSurahAyahs.isNotEmpty) {
        final sectionAyahs = List<AyahItem>.from(currentSurahAyahs);
        pageSections.add(
          Text.rich(
            TextSpan(
              children: [
                for (final ayah in sectionAyahs)
                  ..._buildAyahSpans(context, ayah, defaultTextColor),
              ],
            ),
            textAlign: TextAlign.justify,
            textDirection: TextDirection.rtl,
            textHeightBehavior: const TextHeightBehavior(
              leadingDistribution: TextLeadingDistribution.even,
            ),
          ),
        );
        currentSurahAyahs.clear();
      }
    }

    for (final ayah in ayahs) {
      final sNum = ayah.surahNumber ?? QuranDataSource.getSurahForPage(widget.pageNumber).number;
      // If a new Surah starts (verse 1) or surah number changes:
      if (ayah.numberInSurah == 1 || (currentSectionSurahNumber != null && currentSectionSurahNumber != sNum)) {
        flushCurrentSection();
        currentSectionSurahNumber = sNum;

        final surahInfo = QuranDataSource.surahs.firstWhere(
          (s) => s.number == sNum,
          orElse: () => QuranDataSource.getSurahForPage(widget.pageNumber),
        );

        // Surah Header Banner (Medina calligraphy style)
        pageSections.add(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            margin: const EdgeInsets.only(top: 8, bottom: 14),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xFF162B21) : const Color(0xFFF3EBE0),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'آياتها ${surahInfo.ayahCount}',
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
                Text(
                  '﴿ سُورَةُ ${surahInfo.name} ﴾',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.amiri(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  surahInfo.revelationType,
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
        );

        // Basmalah (all Surahs except At-Tawbah (9) and Al-Fatiha (1) whose verse 1 is Basmalah)
        if (surahInfo.number != 9 && surahInfo.number != 1) {
          pageSections.add(
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              child: Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: GoogleFonts.amiri(
                  fontSize: widget.fontSize + 3,
                  fontWeight: FontWeight.bold,
                  color: widget.isDark ? const Color(0xFFE2D6C0) : const Color(0xFF1B3D2F),
                ),
              ),
            ),
          );
        }
      }
      currentSurahAyahs.add(ayah);
    }
    flushCurrentSection();

    if (widget.isVerticalFlow) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onMushafTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          decoration: BoxDecoration(
            color: widget.isDark
                ? const Color(0xFF122119)
                : Colors.white.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppColors.primary.withValues(alpha: 0.12),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...pageSections,
              const SizedBox(height: 18),
              _buildPageFooter(),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onMushafTap,
          child: NotificationListener<ScrollNotification>(
            onNotification: (scrollInfo) {
              if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 25 ||
                  scrollInfo.metrics.maxScrollExtent <= 0) {
                widget.onScrollToEnd();
              }
              if (scrollInfo is ScrollUpdateNotification) {
                final delta = scrollInfo.scrollDelta;
                if (delta != null && delta > 85) {
                  widget.onScrollFast();
                }
              }
              return false;
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 38).clamp(0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        ...pageSections,
                      ],
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 18),
                        _buildPageFooter(),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Builds continuous spans for an Ayah with synchronized audio highlight and tap recognizer
  List<InlineSpan> _buildAyahSpans(BuildContext context, AyahItem ayah, Color defaultColor) {
    final spans = <InlineSpan>[];
    final ayahKey = widget.ayahKeys.putIfAbsent(ayah.number, () => GlobalKey());

    // Invisible anchor widget to scroll the beginning of this Ayah right into the reader's view
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: SizedBox(key: ayahKey, width: 0, height: 0),
      ),
    );

    final audio = QuranAudioController.instance;
    final currentSurah = QuranDataSource.getSurahForPage(widget.pageNumber);

    // Synchronized Audio Recitation Highlight
    final isPlayingThisAyah = audio.hasActiveAudio &&
        audio.isPlaying &&
        audio.currentSurahNumber == (ayah.surahNumber ?? currentSurah.number) &&
        audio.currentAyahNumber == ayah.numberInSurah;

    // Synchronized Live Voice Recitation Highlight (only when voice mode is actually active)
    final isVoiceHighlighted = widget.isVoiceActive && widget.voiceActiveAyahNumber == ayah.number;

    // Golden Mutashabihat Highlight (المتشابهات في السور)
    final isMutashabihHighlighted = widget.showMutashabihat &&
        MutashabihatService.instance.hasMutashabihat(ayah.number);

    final rawTajweedWords = TajweedEngine.parseAyahWords(
      text: ayah.text,
      defaultColor: defaultColor,
      fontSize: widget.fontSize,
      height: widget.lineSpacing,
      isTajweedEnabled: widget.isTajweed,
    );

    final bool isEntireAyahRevealed = !widget.isTarteelBlurMode || widget.revealedAyahsOnPage.contains(ayah.number);
    final int revealedWords = widget.revealedWordsCountPerAyah[ayah.number] ?? 0;

    final revealRecognizer = _createRecognizer(() {
      widget.onRevealAyah(ayah.number, rawTajweedWords.length);
    });

    // Word-by-word real-time highlight colors (text + underline, avoiding backgroundColor
    // which bleeds across lines in Flutter's TextAlign.justify + RTL + WidgetSpan).
    final Color correctTextColor = widget.isDark
        ? const Color(0xFF81C784)
        : const Color(0xFF1B5E20);
    final Color activeWordUnderlineColor = widget.isDark
        ? const Color(0xFFFFCA28)
        : const Color(0xFFD97706);
    final Color playingAyahTextColor = widget.isDark
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF0F6B43);

    int wordLogicIdx = 0;
    int quranWordPos = 0;

    // Attach direct tap recognizer to EVERY word so tapping anywhere on an Ayah
    // opens AyahDetailSheet immediately with that specific word pre-selected!
    for (int wIdx = 0; wIdx < rawTajweedWords.length; wIdx++) {
      final wordSpans = rawTajweedWords[wIdx];
      final plainWord = wordSpans.map((s) => s.text ?? '').join().trim();
      final isDecorativeSymbol = plainWord == '۞' || plainWord == '\u06DE' || plainWord.isEmpty;
      final isSpokenWord = !QuranAudioService.isDecorativeOrWaqfToken(plainWord);

      final int effectiveIdx = wordLogicIdx;
      if (!isDecorativeSymbol) {
        wordLogicIdx++;
      }
      if (isSpokenWord) {
        quranWordPos++;
      }
      final int capturedWordPos = isSpokenWord ? quranWordPos : (quranWordPos > 0 ? quranWordPos : 1);
      final String capturedWordText = plainWord;

      final isWordBlurred = !isEntireAyahRevealed && !isDecorativeSymbol && effectiveIdx >= revealedWords;

      final TapGestureRecognizer wordTapRecognizer = _createRecognizer(() {
        if (widget.isVoiceActive && widget.onSelectAyahForVoice != null) {
          widget.onSelectAyahForVoice!(ayah);
        } else {
          AyahDetailSheet.show(
            context,
            ayah,
            isTajweedEnabled: widget.isTajweed,
            onNavigateToPage: widget.onNavigateToPage,
            openMutashabihatFirst: isMutashabihHighlighted,
            initialSelectedWordPosition: isSpokenWord ? capturedWordPos : null,
            initialSelectedWordText: isSpokenWord ? capturedWordText : null,
          );
        }
      });

      Color? overrideColor;
      TextDecoration? wordDecoration;
      Color? wordDecorationColor;
      TextDecorationStyle? wordDecorationStyle;
      double? wordDecorationThickness;

      if (isVoiceHighlighted && !isDecorativeSymbol) {
        if (effectiveIdx < revealedWords) {
          // Word recited correctly
          overrideColor = correctTextColor;
        } else if (effectiveIdx == revealedWords) {
          // Currently expected word
          if (widget.isRecitationError) {
            overrideColor = Colors.redAccent;
            wordDecoration = TextDecoration.underline;
            wordDecorationColor = Colors.red;
            wordDecorationStyle = TextDecorationStyle.wavy;
            wordDecorationThickness = 2.0;
          } else {
            wordDecoration = TextDecoration.underline;
            wordDecorationColor = activeWordUnderlineColor;
            wordDecorationThickness = 2.5;
          }
        }
      } else if (isPlayingThisAyah && !isDecorativeSymbol) {
        overrideColor = playingAyahTextColor;
      } else if (isMutashabihHighlighted && !isDecorativeSymbol) {
        if (!widget.isTajweed) {
          overrideColor = widget.isDark
              ? const Color(0xFFFFD54F)
              : const Color(0xFF946600);
        }
        wordDecoration = TextDecoration.underline;
        wordDecorationColor = widget.isDark
            ? const Color(0xFFFFD54F).withValues(alpha: 0.72)
            : const Color(0xFFD4AF37).withValues(alpha: 0.85);
        wordDecorationThickness = 1.6;
      }

      for (final span in wordSpans) {
        spans.add(
          TextSpan(
            text: span.text,
            style: span.style?.copyWith(
              color: isWordBlurred ? null : (overrideColor ?? span.style?.color),
              decoration: wordDecoration,
              decorationColor: wordDecorationColor,
              decorationStyle: wordDecorationStyle,
              decorationThickness: wordDecorationThickness,
              foreground: isWordBlurred
                  ? (Paint()
                    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0)
                    ..color = (span.style?.color ?? defaultColor).withValues(alpha: 0.35))
                  : null,
            ),
            recognizer: isWordBlurred ? revealRecognizer : wordTapRecognizer,
          ),
        );
      }
    }

    // Space before marker so final cursive glyphs (e.g., م، ن، ي) are never clipped
    spans.add(
      TextSpan(
        text: ' ',
        style: GoogleFonts.amiri(
          fontSize: widget.fontSize,
          height: widget.lineSpacing,
        ),
      ),
    );

    // Embed authentic Islamic Ayah Rosette Marker with dynamic highlight
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: IslamicAyahMarker(
          number: ayah.numberInSurah,
          isDark: widget.isDark,
          isSelected: isPlayingThisAyah || isVoiceHighlighted,
          isMutashabih: isMutashabihHighlighted,
          onTap: () {
            if (widget.isVoiceActive && widget.onSelectAyahForVoice != null) {
              widget.onSelectAyahForVoice!(ayah);
            } else if (!isEntireAyahRevealed) {
              widget.onRevealAyah(ayah.number, rawTajweedWords.length);
            } else {
              AyahDetailSheet.show(
                context,
                ayah,
                isTajweedEnabled: widget.isTajweed,
                onNavigateToPage: widget.onNavigateToPage,
                openMutashabihatFirst: isMutashabihHighlighted,
              );
            }
          },
        ),
      ),
    );

    // Space after marker
    spans.add(
      TextSpan(
        text: ' ',
        style: GoogleFonts.amiri(
          fontSize: widget.fontSize,
          height: widget.lineSpacing,
        ),
      ),
    );

    return spans;
  }
}
