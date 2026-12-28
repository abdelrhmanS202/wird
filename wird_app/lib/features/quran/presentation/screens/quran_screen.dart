import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../../../core/services/wird_widget_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';
import '../../../hifz/presentation/cubit/hifz_cubit.dart';
import '../../../hifz/presentation/cubit/hifz_state.dart';
import '../../../prayer_times/data/services/prayer_times_service.dart';
import '../../../prayer_times/presentation/cubit/prayer_times_cubit.dart';
import '../../../wird_manager/domain/entities/wird_entity.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../../wird_manager/presentation/cubit/wird_state.dart';
import '../../../wird_manager/presentation/widgets/wird_celebration_dialog.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../../data/services/mushaf_bookmark_service.dart';
import '../../data/services/mutashabihat_service.dart';
import '../controllers/mushaf_voice_recitation_controller.dart';
import '../services/quran_audio_service.dart';
import '../widgets/islamic_ayah_marker.dart';
import '../widgets/mushaf_bookmarks_sheet.dart';
import '../widgets/mushaf_floating_bar.dart';
import '../widgets/mushaf_overlay_banners.dart';
import '../widgets/quran_appearance_sheet.dart';
import '../widgets/quran_session_banners.dart';
import '../widgets/tarteel_mushaf_page_view.dart';

class QuranScreen extends StatefulWidget {
  final int? initialPage;
  final int? wirdId;
  final int? targetUnits;
  final bool? controlsVisible;
  final bool isTabActive;
  final ValueChanged<bool>? onControlsVisibilityChanged;

  const QuranScreen({
    super.key,
    this.initialPage,
    this.wirdId,
    this.targetUnits,
    this.controlsVisible,
    this.isTabActive = true,
    this.onControlsVisibilityChanged,
  });

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late PageController _pageController;
  final ScrollController _verticalScrollController = ScrollController();
  final Key _verticalCenterKey = const ValueKey('vertical_center_sliver');
  final Map<int, GlobalKey> _verticalPageKeys = {};
  int _verticalAnchorPage = 1;
  late int _currentPage;
  bool _showControls = true;
  bool _showSettingsPopover = false;
  String? _paperTheme; // 'paper' | 'light' | 'dark'
  bool _isTajweed = true;
  bool _showMutashabihat = false;
  double _fontSize = 23.0;
  double _lineSpacing = 2.3;
  Axis _scrollDirection = Axis.horizontal;

  // Smooth Auto-Scroll Engine (التمرير التلقائي الهادئ)
  bool _isAutoScrolling = false;
  bool _isAutoScrollPaused = false;
  double _autoScrollSpeed = 1.0;
  Ticker? _autoScrollTicker;
  Duration _lastAutoScrollElapsed = Duration.zero;

  int _sessionStartPage = 1;
  int _sessionEndTargetPage = 1;
  int _sessionTargetUnits = 0;
  int _highestPageReached = 1;
  bool _targetCelebrated = false;
  bool _isSessionInitialized = false;
  bool _isWirdCompletedInitially = false;
  WirdEntity? _activeWird;

  // Anti-Skimming & Tadabbur Engine (runs silently in background: 1 minute per page)
  static const int _minDwellSecondsPerPage = 60; // 1 minute per page
  final Map<int, int> _pageDwellSeconds = {};
  final Map<int, bool> _pageScrolledToEnd = {};
  final Set<int> _verifiedPages = {};
  Timer? _dwellTimer;
  bool _isAppResumed = true;
  bool _showTamahalWarning = false;
  Timer? _tamahalTimer;
  Timer? _lastPageSyncTimer;
  bool _hasUserNavigated = false;

  // Ayah Auto-Scroll Engine (الآية قصادي على طول)
  final Map<int, GlobalKey> _ayahKeys = {};
  int? _lastScrolledAyahNumber;

  // Cached references so dispose() never touches deactivated BuildContext
  PrayerTimesService? _cachedPrayerTimesService;
  WirdCubit? _cachedWirdCubit;
  KhatmahCubit? _cachedKhatmahCubit;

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
    WidgetsBinding.instance.addObserver(this);
    _showControls = widget.controlsVisible ?? true;
    int? initialResolved = widget.initialPage;
    if (initialResolved == null) {
      try {
        initialResolved = context.read<PrayerTimesCubit>().service.mushafBookmarkPage;
      } catch (_) {}
    }
    _currentPage = (initialResolved ?? 1).clamp(1, 604);
    _verticalAnchorPage = _currentPage;
    _highestPageReached = _currentPage;
    _pageController = PageController(initialPage: _currentPage - 1);
    _autoScrollTicker = createTicker(_onAutoScrollTick);
    QuranAudioController.instance.addListener(_onAudioChanged);
    MushafBookmarkService.instance.addListener(_onBookmarksOrMutashabihatChanged);
    MutashabihatService.instance.addListener(_onBookmarksOrMutashabihatChanged);
    _loadPreferences();
    _loadBookmark();
    _startDwellTimer();

    _recitationController = MushafVoiceRecitationController(
      getCurrentPage: () => _currentPage,
      onNavigateToPage: _goToPage,
      onScrollToAyah: _scrollToAyah,
      onAutoProgress: _checkAutoProgress,
      getActiveHifzPlan: _getActiveHifzPlan,
      onRecordHifzSession: (planId, score) {
        if (!mounted) return;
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

  @override
  void didUpdateWidget(covariant QuranScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controlsVisible != null && widget.controlsVisible != _showControls) {
      _showControls = widget.controlsVisible!;
    }
  }

  void _setControlsVisible(bool visible) {
    if (_showControls == visible && !_showSettingsPopover) return;
    setState(() {
      _showControls = visible;
      if (!visible) _showSettingsPopover = false;
    });
    widget.onControlsVisibilityChanged?.call(visible);
  }

  void _enterFocusMode() {
    _setControlsVisible(false);
  }

  void _exitFocusMode() {
    _setControlsVisible(true);
  }

  void _onBookmarksOrMutashabihatChanged() {
    if (mounted) setState(() {});
  }

  int _resolveActiveUserId() {
    try {
      final authState = context.read<AuthCubit>().state;
      if (authState is Authenticated) {
        return authState.user.id;
      }
    } catch (_) {}
    return 0;
  }

  Future<void> _loadBookmark() async {
    try {
      final userId = _resolveActiveUserId();
      final service = context.read<PrayerTimesCubit>().service;
      final legacyBookmark = service.mushafBookmarkPage;

      await MushafBookmarkService.instance.loadForUser(
        userId: userId,
        legacyBookmarkPage: legacyBookmark,
      );

      if (widget.initialPage == null && !_hasUserNavigated) {
        final prefs = await SharedPreferences.getInstance();
        final localLast = prefs.getInt('last_read_quran_page') ?? legacyBookmark;
        if (localLast != null && localLast >= 1 && localLast <= 604 && localLast != _currentPage && mounted && !_hasUserNavigated) {
          _jumpToRestoredPage(localLast);
        }
      }

      if (userId > 0) {
        await service.fetchSettingsFromBackend();
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  void _jumpToRestoredPage(int page) {
    final clamped = page.clamp(1, 604);
    setState(() {
      _currentPage = clamped;
      if (_scrollDirection == Axis.vertical) {
        _verticalAnchorPage = clamped;
      }
      if (clamped > _highestPageReached) {
        _highestPageReached = clamped;
      }
    });
    if (_scrollDirection == Axis.vertical) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _verticalScrollController.hasClients) {
          _verticalScrollController.jumpTo(0);
        }
      });
    } else if (_pageController.hasClients) {
      _pageController.jumpToPage(clamped - 1);
    }
  }

  void _persistLastReadPage(int pageNumber) {
    SharedPreferences.getInstance().then((prefs) {
      prefs.setInt('last_read_quran_page', pageNumber);
    });
    WirdWidgetService.updateWidgetData(lastReadPage: pageNumber);
  }

  Future<void> _openAddBookmarkSheet() async {
    final saved = await MushafBookmarkEditorSheet.show(
      context,
      pageNumber: _currentPage,
    );
    if (saved && mounted) {
      try {
        unawaited(context.read<PrayerTimesCubit>().service.syncSettingsToBackend());
      } catch (_) {}
    }
  }

  Future<void> _openBookmarksLog() async {
    await MushafBookmarksSheet.show(
      context,
      currentPage: _currentPage,
      onSelectPage: _goToPage,
    );
  }

  void _onAutoScrollTick(Duration elapsed) {
    if (!_isAutoScrolling || _isAutoScrollPaused || !mounted) {
      _lastAutoScrollElapsed = elapsed;
      return;
    }
    if (_scrollDirection != Axis.vertical || !_verticalScrollController.hasClients) {
      _lastAutoScrollElapsed = elapsed;
      return;
    }
    if (_lastAutoScrollElapsed == Duration.zero) {
      _lastAutoScrollElapsed = elapsed;
      return;
    }

    final dtMs = (elapsed - _lastAutoScrollElapsed).inMilliseconds;
    _lastAutoScrollElapsed = elapsed;
    if (dtMs <= 0) return;

    final dtSec = (dtMs / 1000.0).clamp(0.0, 0.05);
    final pos = _verticalScrollController.position;
    final nextOffset = pos.pixels + (28.0 * _autoScrollSpeed * dtSec);
    if (nextOffset >= pos.maxScrollExtent) {
      _stopAutoScroll();
      return;
    }
    _verticalScrollController.jumpTo(nextOffset);
  }

  void _toggleAutoScroll() {
    if (_isAutoScrolling) {
      _stopAutoScroll();
      return;
    }
    if (_scrollDirection != Axis.vertical) {
      _onScrollDirectionChanged(Axis.vertical);
    }
    setState(() {
      _isAutoScrolling = true;
      _isAutoScrollPaused = false;
      _lastAutoScrollElapsed = Duration.zero;
    });
    if (!(_autoScrollTicker?.isActive ?? false)) {
      _autoScrollTicker?.start();
    }
  }

  void _toggleAutoScrollPause() {
    if (!_isAutoScrolling) return;
    setState(() {
      _isAutoScrollPaused = !_isAutoScrollPaused;
      _lastAutoScrollElapsed = Duration.zero;
    });
  }

  Future<void> _setAutoScrollSpeed(double speed) async {
    setState(() => _autoScrollSpeed = speed);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('quran_auto_scroll_speed', speed);
    } catch (_) {}
  }

  void _stopAutoScroll() {
    _autoScrollTicker?.stop();
    if (!mounted) return;
    setState(() {
      _isAutoScrolling = false;
      _isAutoScrollPaused = false;
      _lastAutoScrollElapsed = Duration.zero;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
  }

  void _startDwellTimer() {
    _dwellTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !widget.isTabActive || !_isAppResumed) return;
      _pageDwellSeconds[_currentPage] = (_pageDwellSeconds[_currentPage] ?? 0) + 1;
      final newlyVerified = _checkCurrentPageVerified();
      if (newlyVerified) {
        setState(() {});
      }
    });
  }

  bool _checkCurrentPageVerified() {
    final dwell = _pageDwellSeconds[_currentPage] ?? 0;
    if (dwell >= _minDwellSecondsPerPage) {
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
      final savedMutashabihat = prefs.getBool('quran_show_mutashabihat') ?? false;
      final savedAutoScrollSpeed = prefs.getDouble('quran_auto_scroll_speed');
      final savedTheme = prefs.getString('quran_paper_theme');

      if (savedMutashabihat) {
        unawaited(MutashabihatService.instance.ensureLoaded());
      }

      if (mounted) {
        setState(() {
          if (isVertical) _scrollDirection = Axis.vertical;
          if (savedFontSize != null) _fontSize = savedFontSize;
          if (savedLineSpacing != null) _lineSpacing = savedLineSpacing;
          if (savedTajweed != null) _isTajweed = savedTajweed;
          _showMutashabihat = savedMutashabihat;
          if (savedAutoScrollSpeed != null) _autoScrollSpeed = savedAutoScrollSpeed;
          if (savedTheme != null) _paperTheme = savedTheme;
        });
      }
    } catch (_) {}
  }

  Future<void> _setPaperTheme(String theme) async {
    setState(() => _paperTheme = theme);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('quran_paper_theme', theme);
    } catch (_) {}
  }

  Future<void> _saveFontSize(double val) async {
    final clamped = val.clamp(16.0, 36.0);
    setState(() => _fontSize = clamped);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('quran_font_size', clamped);
    } catch (_) {}
  }

  Future<void> _saveLineSpacing(double val) async {
    final clamped = double.parse(val.clamp(1.5, 3.2).toStringAsFixed(1));
    setState(() => _lineSpacing = clamped);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('quran_line_spacing', clamped);
    } catch (_) {}
  }

  Future<void> _saveTajweed(bool val) async {
    setState(() => _isTajweed = val);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('quran_is_tajweed', val);
    } catch (_) {}
  }

  Future<void> _saveMutashabihat(bool val) async {
    setState(() => _showMutashabihat = val);
    if (val) {
      unawaited(MutashabihatService.instance.ensureLoaded());
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('quran_show_mutashabihat', val);
    } catch (_) {}
  }

  void _onScrollDirectionChanged(Axis dir) async {
    setState(() {
      _scrollDirection = dir;
      if (dir == Axis.vertical) {
        _verticalAnchorPage = _currentPage;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (dir == Axis.vertical && _verticalScrollController.hasClients) {
        _verticalScrollController.jumpTo(0);
      } else if (dir == Axis.horizontal && _pageController.hasClients) {
        _pageController.jumpToPage(_currentPage - 1);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('quran_scroll_vertical', dir == Axis.vertical);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _cachedPrayerTimesService ??= context.read<PrayerTimesCubit>().service;
    } catch (_) {}
    try {
      _cachedWirdCubit ??= context.read<WirdCubit>();
    } catch (_) {}
    try {
      _cachedKhatmahCubit ??= context.read<KhatmahCubit>();
    } catch (_) {}
    _initSession();
  }

  void _initSession({bool forceRebindWird = false}) {
    if (_isSessionInitialized && !forceRebindWird) return;

    final wirdState = context.read<WirdCubit>().state;
    if (wirdState is WirdLoaded) {
      if (widget.wirdId != null) {
        _activeWird = wirdState.wirds.where((w) => w.id == widget.wirdId).firstOrNull;
      } else {
        _activeWird = wirdState.wirds.where((w) => w.type == 'quran').firstOrNull;
      }
      _isSessionInitialized = true;
    } else if (widget.targetUnits != null) {
      _isSessionInitialized = true;
    }

    if (widget.targetUnits != null) {
      _sessionTargetUnits = widget.targetUnits!;
      _sessionStartPage = widget.initialPage ?? _currentPage;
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
      _sessionStartPage = widget.initialPage ?? _currentPage;
      _sessionEndTargetPage = widget.initialPage ?? _currentPage;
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

      final wirdId = _activeWird?.id ?? widget.wirdId;
      final startP = _sessionStartPage;
      final endP = _sessionEndTargetPage;
      final nextStart = (endP + 1).clamp(1, 604).toInt();

      // Automatically log progress to WirdCubit (only if a valid Quran wird exists) & KhatmahCubit
      if (wirdId != null) {
        context.read<WirdCubit>().logProgress(
          wirdId: wirdId,
          fromPage: startP,
          toPage: endP,
          readingMode: 'in_app',
        );
      }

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
    if (!_targetCelebrated && !_isWirdCompletedInitially) return;

    // Only log contiguous pages that were actually dwell-verified after _sessionEndTargetPage
    // (never log unread gaps caused by jumping via Surah Index / Bookmark!)
    int lastVerifiedExtraPage = _sessionEndTargetPage;
    while (lastVerifiedExtraPage < 604 && _verifiedPages.contains(lastVerifiedExtraPage + 1)) {
      lastVerifiedExtraPage++;
    }
    if (lastVerifiedExtraPage <= _sessionEndTargetPage) return;

    final extraPages = lastVerifiedExtraPage - _sessionEndTargetPage;
    // Advance _sessionEndTargetPage immediately so PopScope + dispose() never double-log
    final previousEndTarget = _sessionEndTargetPage;
    _sessionEndTargetPage = lastVerifiedExtraPage;
    final wirdId = _activeWird?.id ?? widget.wirdId;
    final startExtra = (previousEndTarget + 1).clamp(1, 604).toInt();
    final nextStart = (lastVerifiedExtraPage + 1).clamp(1, 604).toInt();

    final wirdCubit = _cachedWirdCubit ?? (mounted ? context.read<WirdCubit>() : null);
    final khatmahCubit = _cachedKhatmahCubit ?? (mounted ? context.read<KhatmahCubit>() : null);

    if (wirdId != null) {
      wirdCubit?.logProgress(
        wirdId: wirdId,
        fromPage: _sessionStartPage,
        toPage: lastVerifiedExtraPage,
        readingMode: 'in_app',
      );
    }

    khatmahCubit?.logProgress(
      fromPage: startExtra,
      toPage: lastVerifiedExtraPage,
    );

    if (showCelebration && mounted) {
      WirdCelebrationDialog.show(
        context,
        title: 'ما شاء الله! قراءة إضافية مباركة',
        fromPage: startExtra,
        toPage: lastVerifiedExtraPage,
        targetPages: _sessionTargetUnits,
        nextStartPage: nextStart,
        bonusPages: extraPages,
        isExtraReading: true,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoScrollTicker?.dispose();
    _dwellTimer?.cancel();
    _tamahalTimer?.cancel();
    if (_lastPageSyncTimer?.isActive ?? false) {
      _lastPageSyncTimer?.cancel();
      final prayerService = _cachedPrayerTimesService;
      if (prayerService != null) {
        unawaited(prayerService.syncSettingsToBackend());
      }
    }
    _saveExtraReading(showCelebration: false);
    _recitationController.dispose();
    QuranAudioController.instance.removeListener(_onAudioChanged);
    MushafBookmarkService.instance.removeListener(_onBookmarksOrMutashabihatChanged);
    MutashabihatService.instance.removeListener(_onBookmarksOrMutashabihatChanged);
    _pageController.dispose();
    _verticalScrollController.dispose();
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
        final targetPage = QuranDataSource.getPageForSurahAndAyah(
          audio.currentSurahNumber!,
          audio.currentAyahNumber!,
        );
        final matched = QuranDataSource.getAyah(
          audio.currentSurahNumber!,
          audio.currentAyahNumber!,
        );
        if (targetPage != _currentPage) {
          _goToPage(targetPage);
        }
        if (matched != null) {
          _scrollToAyah(matched.number, delayed: true);
        }
      }
    }
  }

  void _goToPage(int page) {
    final clamped = page.clamp(1, 604);
    _hasUserNavigated = true;
    setState(() {
      _currentPage = clamped;
      if (_scrollDirection == Axis.vertical) {
        _verticalAnchorPage = clamped;
      }
      if (clamped > _highestPageReached) {
        _highestPageReached = clamped;
      }
    });
    if (_scrollDirection == Axis.vertical) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _verticalScrollController.hasClients) {
          _verticalScrollController.jumpTo(0);
        }
      });
    } else if (_pageController.hasClients) {
      _pageController.jumpToPage(clamped - 1);
    }
    _checkAutoProgress();
    _persistLastReadPage(clamped);
  }

  void _onPageActive(int pageNumber) {
    if (_currentPage == pageNumber) return;
    _hasUserNavigated = true;
    setState(() {
      _currentPage = pageNumber;
      _lastScrolledAyahNumber = null;
      if (pageNumber > _highestPageReached) {
        _highestPageReached = pageNumber;
      }
    });
    _recitationController.onPageTurned(pageNumber);
    _checkAutoProgress();
    _persistLastReadPage(pageNumber);
  }

  void _updateCurrentPageFromVerticalScroll() {
    if (_scrollDirection != Axis.vertical || !mounted) return;
    final screenMidY = MediaQuery.of(context).size.height * 0.35;
    int? bestPage;
    double bestDist = double.infinity;

    for (final entry in _verticalPageKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final renderObj = ctx.findRenderObject();
      if (renderObj is! RenderBox || !renderObj.hasSize) continue;
      final topY = renderObj.localToGlobal(Offset.zero).dy;
      final bottomY = topY + renderObj.size.height;
      if (topY <= screenMidY && bottomY >= screenMidY) {
        bestPage = entry.key;
        break;
      }
      final dist = (topY - screenMidY).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestPage = entry.key;
      }
    }

    if (bestPage != null && bestPage != _currentPage) {
      _onPageActive(bestPage);
    }
  }

  Widget _buildVerticalPageItem(int pageNumber, bool isDark) {
    final key = _verticalPageKeys.putIfAbsent(pageNumber, () => GlobalKey());
    return KeyedSubtree(
      key: key,
      child: TarteelMushafPageView(
        pageNumber: pageNumber,
        isDark: isDark,
        fontSize: _fontSize,
        lineSpacing: _lineSpacing,
        isTajweed: _isTajweed,
        showMutashabihat: _showMutashabihat,
        onNavigateToPage: _goToPage,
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
        isVerticalFlow: true,
      ),
    );
  }

  Widget _buildHeaderActionButton({
    required IconData icon,
    required String tooltip,
    required bool isDark,
    required VoidCallback onTap,
    bool isActive = false,
    Color? activeColor,
  }) {
    final bgColor = isActive
        ? (activeColor ?? AppColors.accent).withValues(alpha: 0.14)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05));
    final iconColor = isActive
        ? (activeColor ?? AppColors.accent)
        : (isDark ? AppColors.textPrimaryDark : AppColors.primary);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 20, color: iconColor),
          ),
        ),
      ),
    );
  }

  void _showJuzOrPageSearchSheet({int initialTabIndex = 2}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF13241B)
          : const Color(0xFFFDF7EC),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _JuzOrPageSearchSheet(
        initialTabIndex: initialTabIndex,
        currentPage: _currentPage,
        onSelectPage: (page) {
          Navigator.pop(sheetContext);
          _goToPage(page);
        },
      ),
    );
  }

  Widget _buildSettingsPopover({
    required bool isDark,
    required String effectiveTheme,
    required SurahInfo currentSurah,
  }) {
    final surfaceColor = isDark ? const Color(0xFF162B21) : Colors.white;
    final trackColor = isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF2ECE1);
    final activePillColor = isDark ? AppColors.primary : Colors.white;
    final fontSizeLabel = _fontSize <= 20
        ? 'صغير'
        : (_fontSize >= 27 ? 'كبير' : 'متوسط');

    Widget buildThemeOption(String id, String label) {
      final selected = effectiveTheme == id;
      return Expanded(
        child: GestureDetector(
          onTap: () => _setPaperTheme(id),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: selected ? activePillColor : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected
                    ? (isDark ? Colors.white : AppColors.primary)
                    : (isDark ? Colors.white70 : Colors.black54),
              ),
            ),
          ),
        ),
      );
    }

    Widget buildScrollOption(Axis dir, String label) {
      final selected = _scrollDirection == dir;
      return Expanded(
        child: GestureDetector(
          onTap: () => _onScrollDirectionChanged(dir),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: selected ? activePillColor : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected
                    ? (isDark ? Colors.white : AppColors.primary)
                    : (isDark ? Colors.white70 : Colors.black54),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: surfaceColor,
      elevation: 12,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 268,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'مظهر القراءة',
              style: GoogleFonts.rubik(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  buildThemeOption('paper', 'ورقي'),
                  buildThemeOption('light', 'أبيض'),
                  buildThemeOption('dark', 'ليلي'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'حجم الخط',
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
                Text(
                  '$fontSizeLabel (${_fontSize.round()})',
                  style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _saveFontSize(_fontSize - 1.5),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
                    ),
                    child: Text('أ-', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _saveFontSize(_fontSize + 1.5),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
                    ),
                    child: Text('أ+', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'تباعد السطور',
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 19),
                      onPressed: () => _saveLineSpacing(_lineSpacing - 0.1),
                    ),
                    Text(
                      _lineSpacing.toStringAsFixed(1),
                      style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 19),
                      onPressed: () => _saveLineSpacing(_lineSpacing + 0.1),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'اتجاه التصفح',
              style: GoogleFonts.rubik(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  buildScrollOption(Axis.horizontal, 'يمين / شمال'),
                  buildScrollOption(Axis.vertical, 'عمودي'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'ألوان التجويد والتشكيل',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        icon: const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.accent),
                        tooltip: 'دليل ألوان التجويد',
                        onPressed: () {
                          setState(() => _showSettingsPopover = false);
                          QuranAppearanceSheet.showTajweedGuide(context);
                        },
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _isTajweed,
                  activeTrackColor: AppColors.primary,
                  onChanged: _saveTajweed,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 15,
                        color: Color(0xFFD4AF37),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'المتشابهات في السور',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                        icon: const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFD4AF37)),
                        tooltip: 'تمييز الآيات المتشابهة باللون الذهبي',
                        onPressed: () {
                          setState(() => _showSettingsPopover = false);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'عند تفعيل المتشابهات تُميَّز الآيات المتشابهة في السور باللون الذهبي؛ اضغط على أي آية ذهبية لعرض مواضعها والانتقال إليها.',
                                style: GoogleFonts.rubik(fontSize: 12),
                              ),
                              backgroundColor: AppColors.primary,
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _showMutashabihat,
                  activeTrackColor: const Color(0xFFC5961B),
                  onChanged: _saveMutashabihat,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'بطاقة السورة',
                          style: GoogleFonts.rubik(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'سورة ${currentSurah.name} • ${IslamicAyahMarker.toArabicDigits(currentSurah.ayahCount)} آية • ${currentSurah.revelationType}',
                          style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  HifzPlanEntity? _getActiveHifzPlan() {
    if (!mounted) return null;
    try {
      final hifzState = context.read<HifzCubit>().state;
      if (hifzState is HifzLoaded) {
        final plan = hifzState.activePlan;
        final planStartPage = QuranDataSource.getPageForSurahAndAyah(plan.surahNumber, plan.startAyah);
        final planEndPage = QuranDataSource.getPageForSurahAndAyah(plan.surahNumber, plan.endAyah);
        if (_currentPage >= planStartPage && _currentPage <= planEndPage) {
          return plan;
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTheme = _paperTheme ??
        (Theme.of(context).brightness == Brightness.dark ? 'dark' : 'paper');
    final isDark = effectiveTheme == 'dark';
    final currentSurah = QuranDataSource.getSurahForPage(_currentPage);
    final currentJuz = QuranDataSource.getJuzForPage(_currentPage);
    final pageBgColor = isDark
        ? const Color(0xFF0D1912)
        : (effectiveTheme == 'light' ? Colors.white : const Color(0xFFFDF7EC));
    final activeHifz = _getActiveHifzPlan();

    return BlocListener<WirdCubit, WirdState>(
      listener: (context, state) {
        if (state is WirdLoaded && _activeWird == null) {
          _initSession(forceRebindWird: true);
          if (mounted) setState(() {});
        }
      },
      child: PopScope(
        canPop: true,
        onPopInvokedWithResult: (didPop, result) {
          _saveExtraReading(showCelebration: false);
        },
        child: Scaffold(
        backgroundColor: pageBgColor,
        body: Stack(
          children: [
            // Main Tarteel Mushaf Page Flow (Controls stay visible unless Focus Mode is enabled)
            SafeArea(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification is ScrollStartNotification &&
                      notification.dragDetails != null) {
                    if (_showSettingsPopover) {
                      setState(() => _showSettingsPopover = false);
                    }
                    if (_isAutoScrolling && !_isAutoScrollPaused) {
                      setState(() => _isAutoScrollPaused = true);
                    }
                  }
                  if (notification is ScrollUpdateNotification &&
                      _scrollDirection == Axis.vertical) {
                    _updateCurrentPageFromVerticalScroll();
                  }
                  return false;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_showSettingsPopover) {
                      setState(() => _showSettingsPopover = false);
                    }
                  },
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.only(top: _showControls ? 106 : 0),
                    child: _scrollDirection == Axis.vertical
                        ? CustomScrollView(
                            controller: _verticalScrollController,
                            center: _verticalCenterKey,
                            slivers: [
                              if (_verticalAnchorPage > 1)
                                SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      final pageNumber = _verticalAnchorPage - 1 - index;
                                      return _buildVerticalPageItem(pageNumber, isDark);
                                    },
                                    childCount: _verticalAnchorPage - 1,
                                  ),
                                ),
                              SliverList(
                                key: _verticalCenterKey,
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final pageNumber = _verticalAnchorPage + index;
                                    return _buildVerticalPageItem(pageNumber, isDark);
                                  },
                                  childCount: 604 - _verticalAnchorPage + 1,
                                ),
                              ),
                            ],
                          )
                        : PageView.builder(
                            controller: _pageController,
                            scrollDirection: Axis.horizontal,
                            itemCount: 604,
                            onPageChanged: (index) => _onPageActive(index + 1),
                            itemBuilder: (context, index) {
                              final pageNumber = index + 1;
                              return TarteelMushafPageView(
                                pageNumber: pageNumber,
                                isDark: isDark,
                                fontSize: _fontSize,
                                lineSpacing: _lineSpacing,
                                isTajweed: _isTajweed,
                                showMutashabihat: _showMutashabihat,
                                onNavigateToPage: _goToPage,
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
                ),
              ),
            ),

            // Animated Physical Mushaf Bookmark Ribbon (شريط العلامة — لا يغطي اسم السورة أو نوعها)
            Builder(
              builder: (_) {
                final pageBookmarks = MushafBookmarkService.instance.bookmarksForPage(_currentPage);
                final activeBookmark = pageBookmarks.isNotEmpty ? pageBookmarks.first : null;
                return Positioned(
                  top: _showControls ? 104 : 0,
                  left: 6,
                  child: SafeArea(
                    child: _MushafBookmarkRibbon(
                      isVisible: activeBookmark != null,
                      color: activeBookmark?.color ?? const Color(0xFFB71C1C),
                      count: pageBookmarks.length,
                      onTap: _openBookmarksLog,
                    ),
                  ),
                );
              },
            ),

            // Top Chrome Overlay (Single-row HCI Header + optional Hifz/Target banners)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                ignoring: !_showControls,
                child: AnimatedSlide(
                  offset: _showControls ? Offset.zero : const Offset(0, -1),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: _showControls ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: pageBgColor.withValues(alpha: 0.90),
                            border: Border(
                              bottom: BorderSide(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.08),
                                width: 1,
                              ),
                            ),
                          ),
                          child: SafeArea(
                            bottom: false,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: 60,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        if (Navigator.canPop(context)) ...[
                                          _buildHeaderActionButton(
                                            icon: Icons.arrow_back_ios_new_rounded,
                                            tooltip: 'رجوع',
                                            isDark: isDark,
                                            onTap: () => Navigator.maybePop(context),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        // 1. Unified Context Block (Surah + Juz/Revelation/Page)
                                        Expanded(
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(12),
                                            onTap: () => _showJuzOrPageSearchSheet(initialTabIndex: 0),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          'سورة ${currentSurah.name}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: GoogleFonts.rubik(
                                                            fontSize: 16,
                                                            fontWeight: FontWeight.bold,
                                                            height: 1.15,
                                                            color: isDark
                                                                ? AppColors.textPrimaryDark
                                                                : AppColors.primary,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Icon(
                                                        Icons.keyboard_arrow_down_rounded,
                                                        size: 18,
                                                        color: isDark
                                                            ? AppColors.textSecondaryDark
                                                            : AppColors.primary.withValues(alpha: 0.7),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'الجزء ${IslamicAyahMarker.toArabicDigits(currentJuz)} • ${currentSurah.revelationType}',
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.rubik(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.w500,
                                                      color: isDark
                                                          ? AppColors.textSecondaryDark
                                                          : AppColors.textSecondaryLight,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        // 2. Strictly 3 Primary Action Buttons (40x40, 8px spacing)
                                        _buildHeaderActionButton(
                                          icon: Icons.search_rounded,
                                          tooltip: 'السور والأجزاء والصفحات',
                                          isDark: isDark,
                                          onTap: () {
                                            if (_showSettingsPopover) {
                                              setState(() => _showSettingsPopover = false);
                                            }
                                            _showJuzOrPageSearchSheet(initialTabIndex: 0);
                                          },
                                        ),
                                        const SizedBox(width: 8),
                                        Builder(
                                          builder: (_) {
                                            final pageBookmarks = MushafBookmarkService.instance.bookmarksForPage(_currentPage);
                                            final hasHere = pageBookmarks.isNotEmpty;
                                            final bmColor = hasHere
                                                ? pageBookmarks.first.color
                                                : const Color(0xFFB71C1C);
                                            return _buildHeaderActionButton(
                                              icon: hasHere
                                                  ? Icons.bookmark_added_rounded
                                                  : Icons.bookmark_add_outlined,
                                              tooltip: 'إضافة علامة لهذه الصفحة',
                                              isDark: isDark,
                                              isActive: hasHere,
                                              activeColor: bmColor,
                                              onTap: _openAddBookmarkSheet,
                                            );
                                          },
                                        ),
                                        const SizedBox(width: 8),
                                        _buildHeaderActionButton(
                                          icon: Icons.tune_rounded,
                                          tooltip: 'إعدادات القراءة والمظهر',
                                          isDark: isDark,
                                          isActive: _showSettingsPopover,
                                          activeColor: AppColors.primary,
                                          onTap: () => setState(() => _showSettingsPopover = !_showSettingsPopover),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.black.withValues(alpha: 0.06),
                                ),
                                // Sub-Header Progress & Bookmark Pill Row
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () => _showJuzOrPageSearchSheet(initialTabIndex: 2),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'صفحة ${IslamicAyahMarker.toArabicDigits(_currentPage)} من ٦٠٤',
                                              style: GoogleFonts.rubik(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? AppColors.textPrimaryDark
                                                    : AppColors.primary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            SizedBox(
                                              width: 110,
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(4),
                                                child: LinearProgressIndicator(
                                                  value: _currentPage / 604,
                                                  minHeight: 3,
                                                  backgroundColor: isDark
                                                      ? Colors.white.withValues(alpha: 0.12)
                                                      : Colors.black.withValues(alpha: 0.08),
                                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                                    AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          // Focus Mode Button (فوكس — إخفاء الأدوات للقراءة بتركيز كامل)
                                          InkWell(
                                            borderRadius: BorderRadius.circular(18),
                                            onTap: _enterFocusMode,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? Colors.white.withValues(alpha: 0.08)
                                                    : AppColors.primary.withValues(alpha: 0.08),
                                                borderRadius: BorderRadius.circular(18),
                                                border: Border.all(
                                                  color: isDark
                                                      ? Colors.white.withValues(alpha: 0.16)
                                                      : AppColors.primary.withValues(alpha: 0.22),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.center_focus_strong_rounded,
                                                    size: 14,
                                                    color: isDark ? AppColors.accent : AppColors.primary,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'فوكس',
                                                    style: GoogleFonts.rubik(
                                                      fontSize: 11.5,
                                                      fontWeight: FontWeight.bold,
                                                      color: isDark ? AppColors.accent : AppColors.primary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Builder(
                                            builder: (_) {
                                              final allBookmarks = MushafBookmarkService.instance.bookmarks;
                                              final pageBookmarks = MushafBookmarkService.instance.bookmarksForPage(_currentPage);
                                              final pillColor = pageBookmarks.isNotEmpty
                                                  ? pageBookmarks.first.color
                                                  : (allBookmarks.isNotEmpty
                                                      ? allBookmarks.first.color
                                                      : AppColors.primary);
                                              final pillLabel = allBookmarks.isEmpty
                                                  ? 'سجل العلامات'
                                                  : 'العلامات (${IslamicAyahMarker.toArabicDigits(allBookmarks.length)})';
                                              return InkWell(
                                                borderRadius: BorderRadius.circular(18),
                                                onTap: _openBookmarksLog,
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                                                  decoration: BoxDecoration(
                                                    color: pillColor.withValues(alpha: 0.10),
                                                    borderRadius: BorderRadius.circular(18),
                                                    border: Border.all(
                                                      color: pillColor.withValues(alpha: 0.30),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.bookmarks_rounded,
                                                        size: 14,
                                                        color: pillColor,
                                                      ),
                                                      const SizedBox(width: 5),
                                                      Text(
                                                        pillLabel,
                                                        style: GoogleFonts.rubik(
                                                          fontSize: 11.5,
                                                          fontWeight: FontWeight.bold,
                                                          color: pillColor,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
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
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),

            // Settings Popover Card (anchored top-left under the tune icon, matching screenshot)
            if (_showControls && _showSettingsPopover)
              Positioned(
                top: 66,
                left: 16,
                child: SafeArea(
                  child: _buildSettingsPopover(
                    isDark: isDark,
                    effectiveTheme: effectiveTheme,
                    currentSurah: currentSurah,
                  ),
                ),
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

            // Floating Control Dock (التسميع، الاستماع، العدسة، والتمرير التلقائي)
            Positioned(
              bottom: 18.h,
              left: 20.w,
              right: 20.w,
              child: IgnorePointer(
                ignoring: !(_showControls || _isAutoScrolling),
                child: AnimatedSlide(
                  offset: (_showControls || _isAutoScrolling) ? Offset.zero : const Offset(0, 1.5),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: AnimatedOpacity(
                    opacity: (_showControls || _isAutoScrolling) ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: MushafFloatingBar(
                      isDark: isDark,
                      currentSurah: currentSurah,
                      currentPage: _currentPage,
                      isMushafMicActive: _recitationController.isMicActive,
                      isTarteelBlurMode: _recitationController.isTarteelBlurMode,
                      isAutoScrolling: _isAutoScrolling,
                      isAutoScrollPaused: _isAutoScrollPaused,
                      autoScrollSpeed: _autoScrollSpeed,
                      onToggleMic: _recitationController.toggleMic,
                      onStartTargetedVoice: (s, from, to) {
                        _recitationController.startTargetedRecitation(
                          surahNumber: s,
                          startAyah: from,
                          endAyah: to,
                        );
                      },
                      onToggleBlur: _recitationController.toggleBlurMode,
                      onToggleAutoScroll: _toggleAutoScroll,
                      onToggleAutoScrollPause: _toggleAutoScrollPause,
                      onAutoScrollSpeedChanged: _setAutoScrollSpeed,
                      onStopAutoScroll: _stopAutoScroll,
                    ),
                  ),
                ),
              ),
            ),

            // Floating Exit-Focus Icon Button (تظهر فقط في وضع الفوكس لإرجاع كل الأدوات بضغطة واحدة)
            if (!_showControls)
              Positioned(
                bottom: _isAutoScrolling ? 82.h : 18.h,
                left: 16,
                child: SafeArea(
                  child: Material(
                    color: (isDark ? const Color(0xFF142B1F) : Colors.white).withValues(alpha: 0.88),
                    elevation: 6,
                    shadowColor: Colors.black.withValues(alpha: 0.22),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _exitFocusMode,
                      child: Tooltip(
                        message: 'إظهار الأدوات والخروج من الفوكس',
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                          ),
                          child: Icon(
                            Icons.fullscreen_exit_rounded,
                            size: 22,
                            color: isDark ? AppColors.accent : AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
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
      ),
    );
  }
}

class _JuzOrPageSearchSheet extends StatefulWidget {
  final int initialTabIndex;
  final int currentPage;
  final ValueChanged<int> onSelectPage;

  const _JuzOrPageSearchSheet({
    required this.initialTabIndex,
    required this.currentPage,
    required this.onSelectPage,
  });

  @override
  State<_JuzOrPageSearchSheet> createState() => _JuzOrPageSearchSheetState();
}

class _JuzOrPageSearchSheetState extends State<_JuzOrPageSearchSheet> {
  final TextEditingController _pageController = TextEditingController();
  final TextEditingController _juzController = TextEditingController();
  final TextEditingController _surahController = TextEditingController();
  late int _tabIndex; // 0 = Surah, 1 = Juz, 2 = Page
  String? _errorText;
  String _juzQuery = '';
  String _surahQuery = '';

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex.clamp(0, 2);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _juzController.dispose();
    _surahController.dispose();
    super.dispose();
  }

  void _submitPage() {
    final parsed = int.tryParse(_pageController.text.trim());
    if (parsed == null || parsed < 1 || parsed > 604) {
      setState(() {
        _errorText = 'يرجى إدخال رقم صفحة صحيح بين 1 و 604';
      });
      return;
    }
    widget.onSelectPage(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredSurahs = QuranDataSource.surahs.where((s) {
      if (_surahQuery.isEmpty) return true;
      return s.name.contains(_surahQuery) ||
          s.number.toString() == _surahQuery ||
          s.revelationType.contains(_surahQuery);
    }).toList();

    final filteredJuzList = List.generate(30, (i) => i + 1).where((juz) {
      if (_juzQuery.isEmpty) return true;
      final startPage = QuranDataSource.getStartPageForJuz(juz);
      return juz.toString().contains(_juzQuery) ||
          'الجزء $juz'.contains(_juzQuery) ||
          startPage.toString().contains(_juzQuery);
    }).toList();

    Widget buildTabChip(String label, int index) {
      final selected = _tabIndex == index;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            setState(() {
              _tabIndex = index;
              _errorText = null;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary
                  : (isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEFE6D6)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'اختر السورة أو الجزء',
                  style: GoogleFonts.rubik(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : const Color(0xFFEFE6D6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'إغلاق',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                buildTabChip('السورة', 0),
                const SizedBox(width: 8),
                buildTabChip('الجزء', 1),
                const SizedBox(width: 8),
                buildTabChip('الصفحة', 2),
              ],
            ),
            const SizedBox(height: 16),
            if (_tabIndex == 0) ...[
              TextField(
                controller: _surahController,
                onChanged: (val) => setState(() => _surahQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم السورة أو رقمها...',
                  hintStyle: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                  filled: true,
                  fillColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.accent),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 260,
                child: ListView.separated(
                  itemCount: filteredSurahs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, idx) {
                    final s = filteredSurahs[idx];
                    final isCurrentSurah =
                        QuranDataSource.getSurahForPage(widget.currentPage).number == s.number;
                    return Material(
                      color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => widget.onSelectPage(s.startPage),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isCurrentSurah
                                  ? AppColors.primary
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : Colors.black.withValues(alpha: 0.08)),
                              width: isCurrentSurah ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${IslamicAyahMarker.toArabicDigits(s.number)}. سورة ${s.name}',
                                      style: GoogleFonts.rubik(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.revelationType} • ${IslamicAyahMarker.toArabicDigits(s.ayahCount)} آية',
                                      style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : const Color(0xFFF2ECE1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'ص ${IslamicAyahMarker.toArabicDigits(s.startPage)}',
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? AppColors.accent : AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ] else if (_tabIndex == 2) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pageController,
                      autofocus: false,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _submitPage(),
                      onChanged: (_) {
                        if (_errorText != null) {
                          setState(() => _errorText = null);
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'اكتب رقم الصفحة (1 - 604) • الحالية: ${widget.currentPage}',
                        hintStyle: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon: const Icon(Icons.menu_book_rounded, color: AppColors.accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _submitPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('انتقال', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: GoogleFonts.rubik(fontSize: 12, color: Colors.redAccent),
                ),
              ],
            ] else ...[
              TextField(
                controller: _juzController,
                keyboardType: TextInputType.number,
                onChanged: (val) => setState(() => _juzQuery = val.trim()),
                decoration: InputDecoration(
                  hintText: 'ابحث برقم الجزء (مثال: 15) أو رقم الصفحة...',
                  hintStyle: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                  filled: true,
                  fillColor: isDark
                      ? Colors.white.withValues(alpha: 0.07)
                      : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.accent),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 240,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.0,
                  ),
                  itemCount: filteredJuzList.length,
                  itemBuilder: (_, idx) {
                    final juz = filteredJuzList[idx];
                    final startPage = QuranDataSource.getStartPageForJuz(juz);
                    final isCurrentJuz = QuranDataSource.getJuzForPage(widget.currentPage) == juz;
                    return Material(
                      color: isCurrentJuz
                          ? AppColors.primary
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => widget.onSelectPage(startPage),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'الجزء $juz',
                              style: GoogleFonts.rubik(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: isCurrentJuz
                                    ? Colors.white
                                    : (isDark ? Colors.white : AppColors.primary),
                              ),
                            ),
                            Text(
                              'ص $startPage',
                              style: GoogleFonts.rubik(
                                fontSize: 10.5,
                                color: isCurrentJuz
                                    ? Colors.white70
                                    : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MushafBookmarkRibbon extends StatelessWidget {
  final bool isVisible;
  final Color color;
  final int count;
  final VoidCallback onTap;

  const _MushafBookmarkRibbon({
    required this.isVisible,
    this.color = const Color(0xFFB71C1C),
    this.count = 1,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final darker = HSLColor.fromColor(color)
        .withLightness((HSLColor.fromColor(color).lightness - 0.08).clamp(0.0, 1.0))
        .toColor();
    return IgnorePointer(
      ignoring: !isVisible,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: isVisible ? Curves.easeOutBack : Curves.easeInCubic,
          width: 24,
          height: isVisible ? 44 : 0,
          child: ClipPath(
            clipper: _BookmarkRibbonClipper(),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [darker, color],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 6),
              child: isVisible
                  ? (count > 1
                      ? Text(
                          IslamicAyahMarker.toArabicDigits(count),
                          style: GoogleFonts.rubik(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : const Icon(
                          Icons.bookmark_rounded,
                          color: Colors.white,
                          size: 13,
                        ))
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookmarkRibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height)
      ..lineTo(size.width / 2, size.height - 9)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
