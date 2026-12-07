import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../../../core/services/wird_widget_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';
import '../../../hifz/presentation/cubit/hifz_cubit.dart';
import '../../../hifz/presentation/cubit/hifz_state.dart';
import '../../../wird_manager/domain/entities/wird_entity.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../../wird_manager/presentation/cubit/wird_state.dart';
import '../../../wird_manager/presentation/widgets/wird_celebration_dialog.dart';
import '../../data/datasources/quran_data_source.dart';
import '../controllers/mushaf_voice_recitation_controller.dart';
import '../services/quran_audio_service.dart';
import '../widgets/mushaf_floating_bar.dart';
import '../widgets/mushaf_overlay_banners.dart';
import '../widgets/quran_appearance_sheet.dart';
import '../widgets/quran_session_banners.dart';
import '../widgets/surah_index_sheet.dart';
import '../widgets/tarteel_mushaf_page_view.dart';

class QuranScreen extends StatefulWidget {
  final int initialPage;
  final int? wirdId;
  final int? targetUnits;

  const QuranScreen({
    super.key,
    this.initialPage = 1,
    this.wirdId,
    this.targetUnits,
  });

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  late PageController _pageController;
  late int _currentPage;
  bool _isTajweed = true;
  double _fontSize = 23.0;
  double _lineSpacing = 2.3;
  Axis _scrollDirection = Axis.horizontal;

  int _sessionStartPage = 1;
  int _sessionEndTargetPage = 1;
  int _sessionTargetUnits = 0;
  int _highestPageReached = 1;
  bool _targetCelebrated = false;
  bool _isSessionInitialized = false;
  bool _isWirdCompletedInitially = false;
  WirdEntity? _activeWird;

  // Anti-Skimming & Tadabbur Engine
  static const int _minDwellSecondsPerPage = 90; // Minimum 1.5 minutes for genuine tadabbur
  final Map<int, int> _pageDwellSeconds = {};
  final Map<int, bool> _pageScrolledToEnd = {};
  final Set<int> _verifiedPages = {};
  Timer? _dwellTimer;
  bool _showTamahalWarning = false;
  Timer? _tamahalTimer;

  // Ayah Auto-Scroll Engine (الآية قصادي على طول)
  final Map<int, GlobalKey> _ayahKeys = {};
  int? _lastScrolledAyahNumber;

  // Direct Mushaf Voice Recitation & Sequence Controller
  late final MushafVoiceRecitationController _recitationController;

  void _scrollToAyah(int ayahNumber, {bool delayed = false}) {
    if (_lastScrolledAyahNumber == ayahNumber && !delayed) return;
    _lastScrolledAyahNumber = ayahNumber;

    void executeScroll([int retryCount = 0]) {
      if (!mounted) return;
      final key = _ayahKeys[ayahNumber];
      final targetContext = key?.currentContext;
      if (targetContext != null && targetContext.findRenderObject() != null) {
        try {
          Scrollable.ensureVisible(
            targetContext,
            alignment: 0.25,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        } catch (_) {}
      } else if (retryCount < 8) {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) executeScroll(retryCount + 1);
        });
      }
    }

    if (delayed) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) executeScroll();
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        executeScroll();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage.clamp(1, 604);
    _highestPageReached = _currentPage;
    _pageController = PageController(initialPage: _currentPage - 1);
    QuranAudioController.instance.addListener(_onAudioChanged);
    _loadPreferences();
    _startDwellTimer();

    _recitationController = MushafVoiceRecitationController(
      getCurrentPage: () => _currentPage,
      onNavigateToPage: _goToPage,
      onScrollToAyah: _scrollToAyah,
      onAutoProgress: _checkAutoProgress,
      getActiveHifzPlan: _getActiveHifzPlan,
      onRecordHifzSession: (planId, score) {
        context.read<HifzCubit>().recordSession(
          planId: planId,
          sessionType: 'recitation',
          testScore: score,
          repetitionsCompleted: 1,
        );
      },
      onShowSnackBar: (message, {bool isSuccess = false}) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: GoogleFonts.rubik(
                fontSize: 12.sp,
                fontWeight: isSuccess ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            backgroundColor: isSuccess ? AppColors.success : AppColors.primary,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      notifyListeners: () {
        if (mounted) setState(() {});
      },
    );
  }

  void _startDwellTimer() {
    _dwellTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _pageDwellSeconds[_currentPage] = (_pageDwellSeconds[_currentPage] ?? 0) + 1;
      final newlyVerified = _checkCurrentPageVerified();
      if (newlyVerified) {
        setState(() {});
      }
    });
  }

  bool _checkCurrentPageVerified() {
    final dwell = _pageDwellSeconds[_currentPage] ?? 0;
    final scrolled = _pageScrolledToEnd[_currentPage] ?? false;
    if (dwell >= _minDwellSecondsPerPage && scrolled) {
      if (!_verifiedPages.contains(_currentPage)) {
        _verifiedPages.add(_currentPage);
        _checkAutoProgress();
        return true;
      }
    }
    return false;
  }

  void _triggerTamahalWarning() {
    if (_showTamahalWarning) return;
    setState(() => _showTamahalWarning = true);
    _tamahalTimer?.cancel();
    _tamahalTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _showTamahalWarning = false);
    });
  }

  void _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isVertical = prefs.getBool('quran_scroll_vertical') ?? false;
      final savedFontSize = prefs.getDouble('quran_font_size');
      final savedLineSpacing = prefs.getDouble('quran_line_spacing');
      final savedTajweed = prefs.getBool('quran_is_tajweed');

      if (mounted) {
        setState(() {
          if (isVertical) _scrollDirection = Axis.vertical;
          if (savedFontSize != null) _fontSize = savedFontSize;
          if (savedLineSpacing != null) _lineSpacing = savedLineSpacing;
          if (savedTajweed != null) _isTajweed = savedTajweed;
        });
      }
    } catch (_) {}
  }

  void _onScrollDirectionChanged(Axis dir) async {
    setState(() => _scrollDirection = dir);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('quran_scroll_vertical', dir == Axis.vertical);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initSession();
  }

  void _initSession() {
    if (_isSessionInitialized) return;
    _isSessionInitialized = true;

    final wirdState = context.read<WirdCubit>().state;
    if (wirdState is WirdLoaded) {
      if (widget.wirdId != null) {
        _activeWird = wirdState.wirds.where((w) => w.id == widget.wirdId).firstOrNull;
      } else {
        _activeWird = wirdState.wirds.where((w) => w.type == 'quran').firstOrNull;
      }
    }

    if (widget.targetUnits != null) {
      _sessionTargetUnits = widget.targetUnits!;
      _sessionStartPage = widget.initialPage;
      _sessionEndTargetPage = (_sessionStartPage + _sessionTargetUnits - 1).clamp(1, 604);
    } else if (_activeWird != null) {
      _sessionTargetUnits = _activeWird!.targetUnits;
      if (_activeWird!.isCompletedToday) {
        _isWirdCompletedInitially = true;
        _sessionStartPage = _activeWird!.todayCompletedFromPage ?? _activeWird!.todayStartPage;
        _sessionEndTargetPage = _activeWird!.todayCompletedToPage ?? (_sessionStartPage + _sessionTargetUnits - 1).clamp(1, 604);
        _targetCelebrated = true; // Was already completed earlier today
      } else {
        _sessionStartPage = _activeWird!.todayStartPage;
        _sessionEndTargetPage = _activeWird!.todayEndPage;
      }
    } else {
      _sessionTargetUnits = 0;
      _sessionStartPage = widget.initialPage;
      _sessionEndTargetPage = widget.initialPage;
    }

    _highestPageReached = _currentPage;
    if (_activeWird != null && _activeWird!.isCompletedToday && _activeWird!.todayCompletedToPage != null) {
      if (_activeWird!.todayCompletedToPage! > _highestPageReached) {
        _highestPageReached = _activeWird!.todayCompletedToPage!;
      }
    }
  }

  void _checkAutoProgress() {
    if (_sessionTargetUnits <= 0) return;
    if (_targetCelebrated) return;

    // Check that ALL pages from _sessionStartPage to _sessionEndTargetPage are genuinely verified
    bool allPagesVerified = true;
    for (int p = _sessionStartPage; p <= _sessionEndTargetPage; p++) {
      if (!_verifiedPages.contains(p)) {
        allPagesVerified = false;
        break;
      }
    }

    if (allPagesVerified) {
      _targetCelebrated = true;

      final wirdId = _activeWird?.id ?? widget.wirdId ?? 101;
      final startP = _sessionStartPage;
      final endP = _sessionEndTargetPage;
      final nextStart = (endP + 1).clamp(1, 604).toInt();

      // Automatically log progress to WirdCubit & KhatmahCubit
      context.read<WirdCubit>().logProgress(
        wirdId: wirdId,
        fromPage: startP,
        toPage: endP,
        readingMode: 'in_app',
      );

      context.read<KhatmahCubit>().logProgress(
        fromPage: startP,
        toPage: endP,
      );

      // Synchronize with Daily Spiritual Audit and clear persistent pursuit
      WirdAuditSyncHelper.markQuranWirdCompletedToday(source: 'daily_wird');
      WirdPursuitService.clearPursuit();

      // Trigger Celebration Dialog after a short visual delay
      Future.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        WirdCelebrationDialog.show(
          context,
          title: 'مبارك إتمام ورد اليوم بتدبر!',
          fromPage: startP,
          toPage: endP,
          targetPages: _sessionTargetUnits,
          nextStartPage: nextStart,
          bonusPages: 0,
          isExtraReading: false,
        );
      });
    }
  }

  void _saveExtraReading({bool showCelebration = false}) {
    if (_sessionTargetUnits <= 0) return;
    if (_highestPageReached <= _sessionEndTargetPage) return;

    final extraPages = _highestPageReached - _sessionEndTargetPage;
    if (extraPages <= 0) return;

    final wirdId = _activeWird?.id ?? widget.wirdId ?? 101;
    final startExtra = (_sessionEndTargetPage + 1).clamp(1, 604).toInt();
    final nextStart = (_highestPageReached + 1).clamp(1, 604).toInt();

    context.read<WirdCubit>().logProgress(
      wirdId: wirdId,
      fromPage: _sessionStartPage,
      toPage: _highestPageReached,
      readingMode: 'in_app',
    );

    context.read<KhatmahCubit>().logProgress(
      fromPage: startExtra,
      toPage: _highestPageReached,
    );

    if (showCelebration && mounted) {
      WirdCelebrationDialog.show(
        context,
        title: 'ما شاء الله! قراءة إضافية مباركة',
        fromPage: startExtra,
        toPage: _highestPageReached,
        targetPages: _sessionTargetUnits,
        nextStartPage: nextStart,
        bonusPages: extraPages,
        isExtraReading: true,
      );
    }
  }

  @override
  void dispose() {
    _dwellTimer?.cancel();
    _tamahalTimer?.cancel();
    _saveExtraReading(showCelebration: false);
    _recitationController.dispose();
    QuranAudioController.instance.removeListener(_onAudioChanged);
    _pageController.dispose();
    super.dispose();
  }

  void _onAudioChanged() {
    if (!mounted) return;
    setState(() {});

    final audio = QuranAudioController.instance;
    if (audio.isPlaying && audio.currentAyahNumber != null && audio.currentSurahNumber != null) {
      final currentAyahs = QuranDataSource.getAyahsForPage(_currentPage);
      final currentAyahItem = currentAyahs.where(
        (a) => (a.surahNumber ?? audio.currentSurahNumber) == audio.currentSurahNumber &&
            a.numberInSurah == audio.currentAyahNumber,
      ).firstOrNull;

      if (currentAyahItem != null) {
        _scrollToAyah(currentAyahItem.number);
      } else {
        for (int p = 1; p <= 604; p++) {
          final pageAyahs = QuranDataSource.getAyahsForPage(p);
          final matched = pageAyahs.where((a) =>
              (a.surahNumber ?? audio.currentSurahNumber) == audio.currentSurahNumber &&
              a.numberInSurah == audio.currentAyahNumber).firstOrNull;
          if (matched != null) {
            _goToPage(p);
            _scrollToAyah(matched.number, delayed: true);
            break;
          }
        }
      }
    }
  }

  void _goToPage(int page) {
    final clamped = page.clamp(1, 604);
    setState(() {
      _currentPage = clamped;
      if (clamped > _highestPageReached) {
        _highestPageReached = clamped;
      }
    });
    _pageController.jumpToPage(clamped - 1);
    _checkAutoProgress();
  }

  void _openAppearanceSheet() {
    QuranAppearanceSheet.show(
      context,
      isTajweedEnabled: _isTajweed,
      fontSize: _fontSize,
      lineSpacing: _lineSpacing,
      scrollDirection: _scrollDirection,
      onTajweedChanged: (val) {
        setState(() => _isTajweed = val);
        SharedPreferences.getInstance().then((p) => p.setBool('quran_is_tajweed', val));
      },
      onFontSizeChanged: (val) {
        setState(() => _fontSize = val);
        SharedPreferences.getInstance().then((p) => p.setDouble('quran_font_size', val));
      },
      onLineSpacingChanged: (val) {
        setState(() => _lineSpacing = val);
        SharedPreferences.getInstance().then((p) => p.setDouble('quran_line_spacing', val));
      },
      onScrollDirectionChanged: _onScrollDirectionChanged,
    );
  }

  HifzPlanEntity? _getActiveHifzPlan() {
    final hifzState = context.read<HifzCubit>().state;
    if (hifzState is HifzLoaded) {
      final plan = hifzState.activePlan;
      final planStartPage = QuranDataSource.getPageForSurahAndAyah(plan.surahNumber, plan.startAyah);
      final planEndPage = QuranDataSource.getPageForSurahAndAyah(plan.surahNumber, plan.endAyah);
      if (_currentPage >= planStartPage && _currentPage <= planEndPage) {
        return plan;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentSurah = QuranDataSource.getSurahForPage(_currentPage);
    final currentJuz = QuranDataSource.getJuzForPage(_currentPage);
    final pageBgColor = isDark ? const Color(0xFF0D1912) : const Color(0xFFFDF7EC);
    final activeHifz = _getActiveHifzPlan();

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        _saveExtraReading(showCelebration: false);
      },
      child: Scaffold(
        backgroundColor: pageBgColor,
        appBar: AppBar(
          backgroundColor: pageBgColor,
          elevation: 0,
          title: Text(
            'سورة ${currentSurah.name}',
            style: GoogleFonts.rubik(
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
            ),
          ),
          centerTitle: true,
          actions: [
            if (activeHifz != null)
              IconButton(
                icon: Icon(
                  _recitationController.isMicActive ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: AppColors.accent,
                ),
                tooltip: 'تسميع ورد الحفظ المباشر على المصحف',
                onPressed: () {
                  if (_recitationController.isMicActive) {
                    _recitationController.toggleMic();
                  } else {
                    _recitationController.startTargetedRecitation(
                      surahNumber: activeHifz.surahNumber,
                      startAyah: activeHifz.startAyah,
                      endAyah: activeHifz.endAyah,
                    );
                  }
                },
              ),
            IconButton(
              icon: const Icon(Icons.palette_outlined, color: AppColors.accent),
              tooltip: 'مظهر القرآن والعلامات',
              onPressed: _openAppearanceSheet,
            ),
            IconButton(
              icon: const Icon(Icons.info_outline_rounded, color: AppColors.accent),
              tooltip: 'دليل ألوان التجويد في ترتيل',
              onPressed: () => QuranAppearanceSheet.showTajweedGuide(context),
            ),
            IconButton(
              icon: const Icon(Icons.format_list_bulleted_rounded),
              tooltip: 'فهرس السور',
              onPressed: () {
                SurahIndexSheet.show(context, onSelectPage: _goToPage);
              },
            ),
          ],
        ),
        body: Stack(
          children: [
            Column(
              children: [
                // Sub-Header Info: Juz & Page number ONLY
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'الجزء $currentJuz',
                        style: GoogleFonts.rubik(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.accent,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF162B21) : const Color(0xFFF1EAE0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'صفحة $_currentPage من 604',
                          style: GoogleFonts.rubik(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Active Hifz Banner
                if (activeHifz != null)
                  QuranActiveHifzBanner(
                    activeHifz: activeHifz,
                    isMushafMicActive: _recitationController.isMicActive,
                    onToggleMic: _recitationController.toggleMic,
                    onStartTargetedVoice: () {
                      _recitationController.startTargetedRecitation(
                        surahNumber: activeHifz.surahNumber,
                        startAyah: activeHifz.startAyah,
                        endAyah: activeHifz.endAyah,
                      );
                    },
                  ),

                // Top Target & Dynamic Progress Tracking Bar
                QuranTopTargetBar(
                  sessionStartPage: _sessionStartPage,
                  sessionEndTargetPage: _sessionEndTargetPage,
                  sessionTargetUnits: _sessionTargetUnits,
                  verifiedPages: _verifiedPages,
                  isWirdCompletedInitially: _isWirdCompletedInitially,
                  isDark: isDark,
                ),

                // Main Tarteel Mushaf Page Flow
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    scrollDirection: _scrollDirection,
                    itemCount: 604,
                    onPageChanged: (index) {
                      final pageNumber = index + 1;
                      setState(() {
                        _currentPage = pageNumber;
                        _lastScrolledAyahNumber = null;
                        if (pageNumber > _highestPageReached) {
                          _highestPageReached = pageNumber;
                        }
                      });
                      _recitationController.onPageTurned(pageNumber);
                      _checkAutoProgress();
                      SharedPreferences.getInstance().then((prefs) {
                        prefs.setInt('last_read_quran_page', pageNumber);
                      });
                      WirdWidgetService.updateWidgetData(lastReadPage: pageNumber);
                    },
                    itemBuilder: (context, index) {
                      final pageNumber = index + 1;
                      return TarteelMushafPageView(
                        pageNumber: pageNumber,
                        isDark: isDark,
                        fontSize: _fontSize,
                        lineSpacing: _lineSpacing,
                        isTajweed: _isTajweed,
                        isTarteelBlurMode: _recitationController.isTarteelBlurMode,
                        revealedAyahsOnPage: _recitationController.revealedAyahsOnPage,
                        revealedWordsCountPerAyah: _recitationController.revealedWordsCountPerAyah,
                        voiceActiveAyahNumber: _recitationController.voiceActiveAyahNumber,
                        isRecitationError: _recitationController.isRecitationError,
                        isVoiceActive: _recitationController.isMicActive,
                        onSelectAyahForVoice: _recitationController.setVoiceAyah,
                        ayahKeys: _ayahKeys,
                        pageDwellSeconds: _pageDwellSeconds[pageNumber] ?? 0,
                        minDwellSecondsPerPage: _minDwellSecondsPerPage,
                        isPageVerified: _verifiedPages.contains(pageNumber),
                        onScrollToEnd: () {
                          if (_pageScrolledToEnd[pageNumber] != true) {
                            _pageScrolledToEnd[pageNumber] = true;
                            _checkCurrentPageVerified();
                          }
                        },
                        onScrollFast: _triggerTamahalWarning,
                        onRevealAyah: _recitationController.revealAyah,
                      );
                    },
                  ),
                ),
              ],
            ),

            // Live Voice Recitation Listening / Error / Model Download Pill
            if (_recitationController.isMicActive || _recitationController.isDownloadingModel)
              Positioned(
                bottom: QuranAudioController.instance.hasActiveAudio ? 102.h : 68.h,
                left: 20.w,
                right: 20.w,
                child: MushafListeningBanner(
                  isDark: isDark,
                  isRecitationError: _recitationController.isRecitationError,
                  recitationErrorMessage: _recitationController.recitationErrorMessage,
                  spokenText: _recitationController.liveSpokenText,
                  isDownloadingModel: _recitationController.isDownloadingModel,
                  downloadProgress: _recitationController.modelDownloadProgress,
                  isDiscovering: _recitationController.lockStage == RecitationLockStage.discovering,
                  isCandidate: _recitationController.lockStage == RecitationLockStage.candidate,
                ),
              ),

            // Floating Control Dock (الزر الطاير فوق المصحف: التسميع، الاستماع، العدسة + التحكم بالصوت والسرعة)
            Positioned(
              bottom: 18.h,
              left: 20.w,
              right: 20.w,
              child: MushafFloatingBar(
                isDark: isDark,
                currentSurah: currentSurah,
                currentPage: _currentPage,
                isMushafMicActive: _recitationController.isMicActive,
                isTarteelBlurMode: _recitationController.isTarteelBlurMode,
                onToggleMic: _recitationController.toggleMic,
                onStartTargetedVoice: (s, from, to) {
                  _recitationController.startTargetedRecitation(
                    surahNumber: s,
                    startAyah: from,
                    endAyah: to,
                  );
                },
                onToggleBlur: _recitationController.toggleBlurMode,
              ),
            ),

            // Tamahal (Slow Down) Warning Banner
            if (_showTamahalWarning)
              const Positioned(
                bottom: 80,
                left: 20,
                right: 20,
                child: TamahalWarningBanner(),
              ),
          ],
        ),
      ),
    );
  }
}
