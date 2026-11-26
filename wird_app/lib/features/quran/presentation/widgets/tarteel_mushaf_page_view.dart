import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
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
  final bool isTarteelBlurMode;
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

  const TarteelMushafPageView({
    super.key,
    required this.pageNumber,
    required this.isDark,
    required this.fontSize,
    required this.lineSpacing,
    required this.isTajweed,
    required this.isTarteelBlurMode,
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

  String _formatSeconds(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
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

    return NotificationListener<ScrollNotification>(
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
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        child: Column(
          children: [
            ...pageSections,

            const SizedBox(height: 24),

            // Page Dwell & Tadabbur Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: widget.isPageVerified
                    ? AppColors.success.withValues(alpha: 0.12)
                    : AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.isPageVerified ? Icons.check_circle_rounded : Icons.timer_outlined,
                    size: 15,
                    color: widget.isPageVerified ? AppColors.success : AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.isPageVerified
                        ? 'تم تدبر الصفحة واستيفاء التلاوة المتأنية'
                        : 'تدبر الصفحة: ${_formatSeconds(widget.pageDwellSeconds)} / ${_formatSeconds(widget.minDwellSecondsPerPage)} • مرر لنهاية الصفحة',
                    style: GoogleFonts.rubik(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.isPageVerified ? AppColors.success : AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Medina Page Footer (Authentic flourishes)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 28,
                    height: 1.5,
                    color: AppColors.accent.withValues(alpha: 0.4),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      '—  ${widget.pageNumber}  —',
                      style: GoogleFonts.rubik(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: widget.isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ),
                  Container(
                    width: 28,
                    height: 1.5,
                    color: AppColors.accent.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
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

    // Synchronized Live Voice Recitation Highlight
    final isVoiceHighlighted = widget.voiceActiveAyahNumber == ayah.number;

    // Translucent highlight container background for voice tracking or audio recitation
    final Color? highlightColor;
    if (isVoiceHighlighted) {
      highlightColor = widget.isDark
          ? AppColors.accent.withValues(alpha: 0.35)
          : const Color(0xFFD4EDB8); // Soft refreshing green
    } else if (isPlayingThisAyah) {
      highlightColor = widget.isDark
          ? AppColors.accent.withValues(alpha: 0.28)
          : const Color(0xFFE8F5E9);
    } else {
      highlightColor = null;
    }

    final rawTajweedWords = TajweedEngine.parseAyahWords(
      text: ayah.text,
      defaultColor: defaultColor,
      fontSize: widget.fontSize,
      height: widget.lineSpacing,
      isTajweedEnabled: widget.isTajweed,
    );

    final bool isEntireAyahRevealed = !widget.isTarteelBlurMode || widget.revealedAyahsOnPage.contains(ayah.number);
    final int revealedWords = widget.revealedWordsCountPerAyah[ayah.number] ?? 0;

    // Ayah tap recognizer: if voice is active, tap to select this Ayah for voice recitation; else open detail sheet
    final ayahTapRecognizer = _createRecognizer(() {
      if (widget.isVoiceActive && widget.onSelectAyahForVoice != null) {
        widget.onSelectAyahForVoice!(ayah);
      } else {
        AyahDetailSheet.show(
          context,
          ayah,
          isTajweedEnabled: widget.isTajweed,
        );
      }
    });

    final revealRecognizer = _createRecognizer(() {
      widget.onRevealAyah(ayah.number, rawTajweedWords.length);
    });

    // Word-by-word real-time highlight colors for voice recitation:
    final Color correctWordBg = widget.isDark
        ? const Color(0xFF1B5E20).withValues(alpha: 0.45)
        : const Color(0xFFC8E6C9); // Soft refreshing green for correct word
    final Color currentExpectedWordBg = widget.isDark
        ? const Color(0xFFF57F17).withValues(alpha: 0.35)
        : const Color(0xFFFFF9C4); // Soft warm amber for active listening word
    final Color errorWordBg = widget.isDark
        ? const Color(0xFFB71C1C).withValues(alpha: 0.55)
        : const Color(0xFFFFCDD2); // Distinct warning red for error word

    // Attach tap recognizer and progressive word-by-word reveal (واحدة بواحدة)
    for (int wIdx = 0; wIdx < rawTajweedWords.length; wIdx++) {
      final isWordBlurred = !isEntireAyahRevealed && wIdx >= revealedWords;
      final wordSpans = rawTajweedWords[wIdx];

      Color? wordBg;
      TextDecoration? wordDecoration;
      Color? wordDecorationColor;
      TextDecorationStyle? wordDecorationStyle;

      if (isVoiceHighlighted) {
        if (wIdx < revealedWords) {
          // Word recited correctly!
          wordBg = correctWordBg;
        } else if (wIdx == revealedWords) {
          // Currently expected word
          if (widget.isRecitationError) {
            wordBg = errorWordBg;
            wordDecoration = TextDecoration.underline;
            wordDecorationColor = Colors.red;
            wordDecorationStyle = TextDecorationStyle.wavy;
          } else {
            wordBg = currentExpectedWordBg;
          }
        } else {
          // Upcoming word in this Ayah
          wordBg = null;
        }
      } else if (isPlayingThisAyah) {
        wordBg = highlightColor;
      }

      for (final span in wordSpans) {
        spans.add(
          TextSpan(
            text: span.text,
            style: span.style?.copyWith(
              backgroundColor: wordBg,
              decoration: wordDecoration,
              decorationColor: wordDecorationColor,
              decorationStyle: wordDecorationStyle,
              foreground: isWordBlurred
                  ? (Paint()
                    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0)
                    ..color = (span.style?.color ?? defaultColor).withValues(alpha: 0.35))
                  : null,
            ),
            recognizer: isWordBlurred ? revealRecognizer : ayahTapRecognizer,
          ),
        );
      }
    }

    // Embed authentic Islamic Ayah Rosette Marker with dynamic highlight
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: IslamicAyahMarker(
          number: ayah.numberInSurah,
          isDark: widget.isDark,
          isSelected: isPlayingThisAyah || isVoiceHighlighted,
          onTap: () {
            if (widget.isVoiceActive && widget.onSelectAyahForVoice != null) {
              widget.onSelectAyahForVoice!(ayah);
            } else if (!isEntireAyahRevealed) {
              widget.onRevealAyah(ayah.number, rawTajweedWords.length);
            } else {
              widget.onSelectAyahForVoice?.call(ayah);
              AyahDetailSheet.show(
                context,
                ayah,
                isTajweedEnabled: widget.isTajweed,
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
          backgroundColor: highlightColor,
        ),
      ),
    );

    return spans;
  }
}
