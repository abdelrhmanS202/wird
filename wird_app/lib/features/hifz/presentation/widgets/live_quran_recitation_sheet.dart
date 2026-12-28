import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../../wird_manager/presentation/cubit/wird_state.dart';
import '../../domain/entities/hifz_plan_entity.dart';
import '../cubit/hifz_cubit.dart';
import '../services/quran_speech_service.dart';

enum RecitationMode {
  tarteelConcealment, // Tarteel style: Words hidden until correctly recited
  voiceTracking,      // Karaoke style: Words visible, highlighted as recited
}

class LiveQuranRecitationSheet extends StatefulWidget {
  final HifzPlanEntity? plan;
  final int? surahNumber;
  final String? surahName;
  final int? startAyah;
  final int? endAyah;

  const LiveQuranRecitationSheet({
    super.key,
    this.plan,
    this.surahNumber,
    this.surahName,
    this.startAyah,
    this.endAyah,
  });

  static Future<void> show(
    BuildContext context, {
    HifzPlanEntity? plan,
    int? surahNumber,
    String? surahName,
    int? startAyah,
    int? endAyah,
  }) {
    HifzCubit? hifzCubit;
    WirdCubit? wirdCubit;
    try {
      hifzCubit = context.read<HifzCubit>();
    } catch (_) {
      hifzCubit = di.sl<HifzCubit>();
    }
    try {
      wirdCubit = context.read<WirdCubit>();
    } catch (_) {
      wirdCubit = di.sl<WirdCubit>();
    }

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: hifzCubit ?? di.sl<HifzCubit>()),
          BlocProvider.value(value: wirdCubit ?? di.sl<WirdCubit>()),
        ],
        child: LiveQuranRecitationSheet(
          plan: plan,
          surahNumber: surahNumber,
          surahName: surahName,
          startAyah: startAyah,
          endAyah: endAyah,
        ),
      ),
    );
  }

  @override
  State<LiveQuranRecitationSheet> createState() => _LiveQuranRecitationSheetState();
}

class _LiveQuranRecitationSheetState extends State<LiveQuranRecitationSheet>
    with SingleTickerProviderStateMixin {
  final QuranSpeechService _speechService = QuranSpeechService();

  List<AyahItem> _ayahs = [];
  int _currentAyahIndex = 0;
  List<String> _currentAyahWords = [];
  int _matchedWordCount = 0; // Number of words in the current ayah matched

  RecitationMode _mode = RecitationMode.tarteelConcealment;
  bool _isListening = false;
  String _recognizedLiveText = '';
  bool _isCompletedTarget = false;

  final Stopwatch _sessionStopwatch = Stopwatch();
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _speechService.isListeningNotifier.addListener(_onListeningChanged);
    _speechService.errorNotifier.addListener(_onErrorChanged);

    _loadAyahs();
    _sessionStopwatch.start();
    _initSpeechAndStart();
  }

  void _onListeningChanged() {
    if (mounted) {
      setState(() {
        _isListening = _speechService.isListeningNotifier.value;
      });
    }
  }

  void _onErrorChanged() {
    final err = _speechService.errorNotifier.value;
    if (mounted && err != null && err.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err, style: GoogleFonts.rubik()),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  int get _surahNumber => widget.plan?.surahNumber ?? widget.surahNumber ?? 1;
  String get _surahName => widget.plan?.surahName ?? widget.surahName ?? 'الفاتحة';
  int get _startAyah => widget.plan?.startAyah ?? widget.startAyah ?? 1;
  int get _endAyah => widget.plan?.endAyah ?? widget.endAyah ?? 7;
  int get _totalAyahs => widget.plan?.totalAyahs ?? (_endAyah - _startAyah + 1);

  int _lastMatchedSpokenIndex = -1;

  void _loadAyahs() {
    final list = QuranDataSource.getAyahsRange(
      _surahNumber,
      _startAyah,
      _endAyah,
    );

    if (list.isNotEmpty) {
      _ayahs = list;
    } else {
      _ayahs = List.generate(
        _totalAyahs,
        (i) => AyahItem(
          number: _startAyah + i,
          numberInSurah: _startAyah + i,
          surahNumber: _surahNumber,
          text: 'الآية رقم ${_startAyah + i} من سورة $_surahName',
          page: 1,
          juz: 1,
          surahName: _surahName,
          tafsir: '',
        ),
      );
    }

    _prepareCurrentAyah();
  }

  void _prepareCurrentAyah() {
    if (_ayahs.isEmpty) return;
    final ayah = _ayahs[_currentAyahIndex];
    // Split into clean words, excluding standalone Quranic waqf/decorative tokens (ۖ, ۗ, ۞, etc.)
    final rawWords = ayah.text.split(RegExp(r'\s+'));
    _currentAyahWords = rawWords
        .where((w) => w.trim().isNotEmpty && QuranSpeechService.normalizeArabic(w).isNotEmpty)
        .toList();
    _matchedWordCount = 0;
  }

  Future<void> _initSpeechAndStart() async {
    if (kDebugMode) debugPrint('[HifzRecitationSheet] _initSpeechAndStart() called');
    final success = await _speechService.startListening(
      onResult: _processRecognizedSpeech,
    );
    if (kDebugMode) {
      debugPrint('[HifzRecitationSheet] startListening -> $success (err=${_speechService.errorNotifier.value})');
    }
    if (mounted) {
      setState(() {
        _isListening = success;
      });
    }
  }

  void _processRecognizedSpeech(String text) {
    if (kDebugMode) debugPrint('[HifzRecitationSheet] recognized: "$text"');
    if (!mounted || _isCompletedTarget || _currentAyahWords.isEmpty) return;

    setState(() {
      _recognizedLiveText = text;
    });

    final normalizedFull = QuranSpeechService.normalizeArabic(text);
    final spokenWords = normalizedFull
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    if (spokenWords.isEmpty) return;

    // Detect if speech engine restarted (spoken words became shorter or reset)
    if (spokenWords.length <= _lastMatchedSpokenIndex) {
      _lastMatchedSpokenIndex = -1;
    }

    int matched = _matchedWordCount;
    int searchSpokenIdx = _lastMatchedSpokenIndex + 1;

    while (matched < _currentAyahWords.length && searchSpokenIdx < spokenWords.length) {
      final expectedWord = _currentAyahWords[matched];
      final spoken = spokenWords[searchSpokenIdx];

      if (QuranSpeechService.isWordMatch(spoken, expectedWord)) {
        matched++;
        _lastMatchedSpokenIndex = searchSpokenIdx;
        searchSpokenIdx++;
      } else if (matched + 1 < _currentAyahWords.length &&
          QuranSpeechService.isWordMatch(spoken, _currentAyahWords[matched + 1])) {
        // Lookahead tolerance: user or speech engine missed 1 word, advance safely
        matched += 2;
        _lastMatchedSpokenIndex = searchSpokenIdx;
        searchSpokenIdx++;
      } else {
        searchSpokenIdx++;
      }
    }

    if (matched > _matchedWordCount) {
      setState(() {
        _matchedWordCount = min(matched, _currentAyahWords.length);
      });

      // Check if current Ayah is fully completed
      if (_matchedWordCount >= _currentAyahWords.length) {
        _onAyahCompleted();
      }
    }
  }

  void _onAyahCompleted() {
    if (_currentAyahIndex < _ayahs.length - 1) {
      // Immediate fluid advancement so continuous speech is not interrupted
      setState(() {
        _currentAyahIndex++;
        _prepareCurrentAyah();
      });

      // Continue matching remaining words in the spoken buffer against the new Ayah!
      if (_recognizedLiveText.isNotEmpty) {
        _processRecognizedSpeech(_recognizedLiveText);
      }
    } else {
      // Completed the entire Hifz target!
      _sessionStopwatch.stop();
      setState(() {
        _isCompletedTarget = true;
        _isListening = false;
      });
      _speechService.stopListening();

      // Record in Cubit if linked to a plan
      final duration = _sessionStopwatch.elapsed.inSeconds;
      if (widget.plan != null) {
        context.read<HifzCubit>().recordSession(
              planId: widget.plan!.id,
              sessionType: 'self_test',
              repetitionsCompleted: 1,
              durationSeconds: duration,
              testScore: 100, // Flawless voice recitation!
            );
      }

      // Auto-sync with Wirds Manager if a matching Wird exists
      _syncWirdCompletion();
    }
  }

  void _syncWirdCompletion() {
    try {
      final wirdState = context.read<WirdCubit>().state;
      if (wirdState is WirdLoaded) {
        for (final w in wirdState.wirds) {
          if (w.type == 'hifz' || w.type == 'quran_hifz') {
            context.read<WirdCubit>().markCompletedToday(w.id);
            break;
          }
        }
      }
    } catch (_) {}
  }

  void _toggleMic() async {
    if (_isListening) {
      await _speechService.stopListening();
      if (mounted) setState(() => _isListening = false);
    } else {
      final ok = await _speechService.startListening(
        onResult: _processRecognizedSpeech,
      );
      if (mounted) setState(() => _isListening = ok);
    }
  }

  void _skipNextAyah() {
    if (_currentAyahIndex < _ayahs.length - 1) {
      setState(() {
        _currentAyahIndex++;
        _prepareCurrentAyah();
        _lastMatchedSpokenIndex = -1;
      });
    }
  }

  void _skipPrevAyah() {
    if (_currentAyahIndex > 0) {
      setState(() {
        _currentAyahIndex--;
        _prepareCurrentAyah();
        _lastMatchedSpokenIndex = -1;
      });
    }
  }

  @override
  void dispose() {
    _speechService.isListeningNotifier.removeListener(_onListeningChanged);
    _speechService.errorNotifier.removeListener(_onErrorChanged);
    _pulseController.dispose();
    _speechService.dispose();
    _sessionStopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final currentAyah = _ayahs.isNotEmpty ? _ayahs[_currentAyahIndex] : null;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.mic_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'التسميع المباشر بالميكروفون',
                            style: GoogleFonts.rubik(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: primaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'اقرأ بصوتك وستظهر الآيات كلمة بكلمة فور صحتها',
                            style: GoogleFonts.rubik(
                              fontSize: 11.5,
                              color: secondaryTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                color: secondaryTextColor,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Control & Mode Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Ayah Progress Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'الآية ${_currentAyahIndex + 1} من ${_ayahs.length}',
                    style: GoogleFonts.rubik(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),

                // Mode Toggle Button (Tarteel Concealment vs Voice Tracking)
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _mode = _mode == RecitationMode.tarteelConcealment
                          ? RecitationMode.voiceTracking
                          : RecitationMode.tarteelConcealment;
                    });
                  },
                  icon: Icon(
                    _mode == RecitationMode.tarteelConcealment
                        ? Icons.auto_awesome_rounded
                        : Icons.remove_red_eye_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  label: Text(
                    _mode == RecitationMode.tarteelConcealment
                        ? 'نمط ترتيل (حجب الآيات)'
                        : 'نمط المتابعة (إظهار الكل)',
                    style: GoogleFonts.rubik(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Main Ayah Recitation Area
          Expanded(
            child: _isCompletedTarget
                ? _buildCompletionCelebration(isDark, primaryTextColor, secondaryTextColor)
                : _buildLiveAyahDisplay(isDark, primaryTextColor, secondaryTextColor, currentAyah),
          ),
          const SizedBox(height: 14),

          // Live Recognized Speech Preview Chip
          if (_recognizedLiveText.isNotEmpty && !_isCompletedTarget)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'صوتك: $_recognizedLiveText',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        color: AppColors.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

          // Bottom Controls: Mic, Skip, Finish
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Prev Ayah
              IconButton(
                onPressed: _skipPrevAyah,
                icon: const Icon(Icons.skip_next_rounded), // RTL flip
                iconSize: 28,
                color: AppColors.primary,
              ),

              // Big Pulsating Microphone Button
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final scale = _isListening ? 1.0 + (_pulseController.value * 0.08) : 1.0;
                  return Transform.scale(
                    scale: scale,
                    child: Material(
                      color: _isListening ? AppColors.accent : AppColors.primary,
                      shape: const CircleBorder(),
                      elevation: _isListening ? 4 : 2,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _toggleMic,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Icon(
                            _isListening ? Icons.mic_rounded : Icons.mic_off_rounded,
                            size: 36,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              // Next Ayah
              IconButton(
                onPressed: _skipNextAyah,
                icon: const Icon(Icons.skip_previous_rounded), // RTL flip
                iconSize: 28,
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Helper status label
          Center(
            child: Text(
              _isListening ? 'الميكروفون يستمع.. اتلُ الآن غيباً' : 'اضغط على الميكروفون لبدء التسميع',
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: secondaryTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveAyahDisplay(
    bool isDark,
    Color primaryTextColor,
    Color secondaryTextColor,
    AyahItem? currentAyah,
  ) {
    if (currentAyah == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          // Ayah info header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'سورة $_surahName',
                style: GoogleFonts.rubik(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'آية ${currentAyah.numberInSurah}',
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Words Stream Container (Wrapped to prevent any overflow)
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 10,
                  children: List.generate(_currentAyahWords.length, (index) {
                    final word = _currentAyahWords[index];
                    final isMatched = index < _matchedWordCount;
                    final isNextExpected = index == _matchedWordCount;

                    if (_mode == RecitationMode.tarteelConcealment) {
                      // Tarteel Mode: Revealed upon matching, blurred if not
                      if (isMatched) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            word,
                            style: GoogleFonts.amiri(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        );
                      } else {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ImageFiltered(
                            imageFilter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white10 : Colors.black12,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                word,
                                style: GoogleFonts.amiri(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: primaryTextColor.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                    } else {
                      // Voice Tracking Mode: All words visible, matched highlighted in green
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isMatched
                              ? AppColors.primary.withValues(alpha: 0.15)
                              : (isNextExpected
                                  ? AppColors.accent.withValues(alpha: 0.2)
                                  : Colors.transparent),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          word,
                          style: GoogleFonts.amiri(
                            fontSize: 23,
                            fontWeight: isMatched ? FontWeight.bold : FontWeight.w600,
                            color: isMatched
                                ? AppColors.primary
                                : (isNextExpected
                                    ? AppColors.accent
                                    : primaryTextColor.withValues(alpha: 0.6)),
                          ),
                        ),
                      );
                    }
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Word progress count
          Text(
            'تم نطق: $_matchedWordCount من ${_currentAyahWords.length} كلمات',
            style: GoogleFonts.rubik(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionCelebration(
    bool isDark,
    Color primaryTextColor,
    Color secondaryTextColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 48,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'ما شاء الله لا قوة إلا بالله!',
            style: GoogleFonts.rubik(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'أتممت تسميع ورد الحفظ الصوتي بنجاح تام وإتقان 100%. تم توثيق الإنجاز في أورادك وسجل الحفظ.',
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              fontSize: 13,
              height: 1.5,
              color: secondaryTextColor,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'العودة لصفحة الختمة والحفظ',
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
