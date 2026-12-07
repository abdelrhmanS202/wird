import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../../quran/presentation/services/quran_audio_service.dart';

/// Transit & Commuting Hub (وضع الاستماع المتصل والتفسير الميسر)
///
/// Provides:
/// 1. ZERO-GAP Seamless Recitation with Smart Pre-caching (بدون أي تقطيع بين الآيات).
/// 2. Choice of Top Authentic Reciters (مشاري العفاسي، المنشاوي، الحصري، الدوسري، إلخ).
/// 3. Commuting Speed Control (1.0x, 1.25x, 1.5x).
/// 4. Integrated Simplified Tafseer (التفسير الميسر لقراءة وفهم آيات الورد في دقيقتين).
/// 5. Driving Mode (شاشة القيادة وتوفير البطارية).
class TransitModeSheet extends StatefulWidget {
  final int startPage;
  final int endPage;
  final VoidCallback onCompletedAsListener;

  const TransitModeSheet({
    super.key,
    required this.startPage,
    required this.endPage,
    required this.onCompletedAsListener,
  });

  static Future<void> show(
    BuildContext context, {
    required int startPage,
    required int endPage,
    required VoidCallback onCompletedAsListener,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransitModeSheet(
        startPage: startPage,
        endPage: endPage,
        onCompletedAsListener: onCompletedAsListener,
      ),
    );
  }

  @override
  State<TransitModeSheet> createState() => _TransitModeSheetState();
}

class _TransitModeSheetState extends State<TransitModeSheet> with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  late TabController _tabController;

  List<AyahItem> _allAyahs = [];
  bool _isLoading = true;
  int _currentAyahIndex = 0;
  bool _isPlaying = false;
  bool _isSessionActive = false;
  double _playbackSpeed = 1.0;
  bool _isDrivingMode = false;

  ReciterModel _selectedReciter = QuranAudioService.availableReciters[2]; // Default: Mishary Alafasy

  StreamSubscription? _completeSub;
  StreamSubscription? _stateSub;
  DateTime? _lastCompletionTime;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initAudioListeners();
    _loadSavedReciterAndPages();
  }

  void _handleAyahCompletion() {
    final now = DateTime.now();
    if (_lastCompletionTime != null &&
        now.difference(_lastCompletionTime!).inMilliseconds < 500) {
      return;
    }
    _lastCompletionTime = now;

    if (_isSessionActive) {
      _playNext();
    }
  }

  void _initAudioListeners() {
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) => _handleAyahCompletion());

    _stateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        if (mounted) setState(() => _isPlaying = false);
        _handleAyahCompletion();
        return;
      }
      if (mounted) {
        setState(() => _isPlaying = (state == PlayerState.playing));
      }
    });
  }

  Future<void> _loadSavedReciterAndPages() async {
    // 1. Load preferred reciter from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final savedReciterId = prefs.getString('transit_preferred_reciter_id');
    if (savedReciterId != null) {
      final match = QuranAudioService.availableReciters.firstWhere(
        (r) => r.id == savedReciterId,
        orElse: () => QuranAudioService.availableReciters[2],
      );
      _selectedReciter = match;
    }

    // 2. Load Ayahs for the target page range
    if (!QuranDataSource.isLoaded) {
      await QuranDataSource.loadQuranData();
    }
    final List<AyahItem> accumulated = [];
    for (int p = widget.startPage; p <= widget.endPage; p++) {
      accumulated.addAll(QuranDataSource.getAyahsForPage(p));
    }

    if (mounted) {
      setState(() {
        _allAyahs = accumulated;
        _isLoading = false;
        _currentAyahIndex = 0;
      });

      // 3. Immediately kick off background high-speed prefetch of all ayahs in the target range
      _batchPrefetchTargetPages();

      if (_allAyahs.isNotEmpty) {
        _playAyahAtIndex(0);
      }
    }
  }

  void _batchPrefetchTargetPages() {
    final List<({int surahNumber, int ayahNumber})> items = [];
    for (final ayah in _allAyahs) {
      final surah = QuranDataSource.getSurahForPage(ayah.page);
      final sNum = ayah.surahNumber ?? surah.number;
      final aNum = ayah.numberInSurah;
      items.add((surahNumber: sNum, ayahNumber: aNum));
    }

    QuranAudioCacheManager.batchPrefetchAyahs(
      subfolder: _selectedReciter.subfolder,
      items: items,
    );
  }

  Future<void> _playAyahAtIndex(int index) async {
    if (index < 0 || index >= _allAyahs.length) {
      _isSessionActive = false;
      if (mounted) setState(() => _isPlaying = false);
      return;
    }

    _isSessionActive = true;
    _currentAyahIndex = index;
    final ayah = _allAyahs[index];
    final surah = QuranDataSource.getSurahForPage(ayah.page);
    final sNum = ayah.surahNumber ?? surah.number;
    final aNum = ayah.numberInSurah;
    final subfolder = _selectedReciter.subfolder;

    // Check high-speed local disk cache first (0ms latency, zero gap!)
    final cachedPath = await QuranAudioCacheManager.getCachedPath(
      subfolder: subfolder,
      surahNumber: sNum,
      ayahNumber: aNum,
    );

    final Source source;
    if (cachedPath != null) {
      source = DeviceFileSource(cachedPath);
    } else {
      final url = QuranAudioService.getAyahAudioUrl(
        subfolder: subfolder,
        surahNumber: sNum,
        ayahNumber: aNum,
      );
      source = UrlSource(url);
      // Immediately cache in background
      QuranAudioCacheManager.prefetchAyah(
        subfolder: subfolder,
        surahNumber: sNum,
        ayahNumber: aNum,
      );
    }

    try {
      await _audioPlayer.setPlaybackRate(_playbackSpeed);
      await _audioPlayer.play(source);
      if (mounted) setState(() => _isPlaying = true);
    } catch (_) {
      try {
        await _audioPlayer.setSource(source);
        await _audioPlayer.setPlaybackRate(_playbackSpeed);
        await _audioPlayer.resume();
        if (mounted) setState(() => _isPlaying = true);
      } catch (_) {
        if (mounted) setState(() => _isPlaying = false);
      }
    }

    // Prefetch next 8 ayahs ahead
    _prefetchUpcomingAyahsFrom(index);
  }

  void _prefetchUpcomingAyahsFrom(int currentIndex) {
    for (int offset = 1; offset <= 8; offset++) {
      final nextIdx = currentIndex + offset;
      if (nextIdx < _allAyahs.length) {
        final ayah = _allAyahs[nextIdx];
        final surah = QuranDataSource.getSurahForPage(ayah.page);
        final sNum = ayah.surahNumber ?? surah.number;
        final aNum = ayah.numberInSurah;
        QuranAudioCacheManager.prefetchAyah(
          subfolder: _selectedReciter.subfolder,
          surahNumber: sNum,
          ayahNumber: aNum,
        );
      }
    }
  }

  void _togglePlayPause() async {
    if (_isPlaying) {
      _isSessionActive = false;
      await _audioPlayer.pause();
      if (mounted) setState(() => _isPlaying = false);
    } else {
      _isSessionActive = true;
      if (_audioPlayer.state == PlayerState.paused) {
        await _audioPlayer.setPlaybackRate(_playbackSpeed);
        await _audioPlayer.resume();
        if (mounted) setState(() => _isPlaying = true);
      } else {
        _playAyahAtIndex(_currentAyahIndex);
      }
    }
  }

  void _playNext() {
    if (_currentAyahIndex + 1 < _allAyahs.length) {
      _playAyahAtIndex(_currentAyahIndex + 1);
    } else {
      _isSessionActive = false;
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  void _playPrevious() {
    if (_currentAyahIndex > 0) {
      _playAyahAtIndex(_currentAyahIndex - 1);
    }
  }

  void _setPlaybackSpeed(double speed) async {
    setState(() => _playbackSpeed = speed);
    await _audioPlayer.setPlaybackRate(speed);
  }

  void _showReciterPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.record_voice_over_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'اختر القارئ المفضل للتلاوة',
                    style: GoogleFonts.rubik(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: QuranAudioService.availableReciters.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final reciter = QuranAudioService.availableReciters[index];
                    final isSelected = reciter.id == _selectedReciter.id;
                    return InkWell(
                      onTap: () async {
                        Navigator.pop(context);
                        setState(() => _selectedReciter = reciter);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('transit_preferred_reciter_id', reciter.id);
                        _batchPrefetchTargetPages();
                        _playAyahAtIndex(_currentAyahIndex);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.12)
                              : (isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF7F4EE)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? AppColors.primary : Colors.transparent,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primary : Colors.grey.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isSelected ? Icons.check_rounded : Icons.person_outline_rounded,
                                color: isSelected ? Colors.white : Colors.grey,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reciter.name,
                                    style: GoogleFonts.rubik(
                                      fontSize: 13.5,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                  Text(
                                    reciter.englishName,
                                    style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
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
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _isSessionActive = false;
    _tabController.dispose();
    _completeSub?.cancel();
    _stateSub?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isDrivingMode) {
      return _buildDrivingHUD(context);
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Header with Driving Mode HUD Toggle
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.headphones_rounded, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'استماع وتفسير الورد اليومي',
                      style: GoogleFonts.rubik(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'من صفحة ${widget.startPage} إلى ${widget.endPage} • تلاوة متصلة بدون تقطيع',
                      style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              // Driving Mode HUD Button
              InkWell(
                onTap: () => setState(() => _isDrivingMode = true),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF13251D) : const Color(0xFFF0EBE1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.accent.withValues(alpha: 0.4), width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.directions_car_filled_rounded, color: AppColors.accent, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        'وضع القيادة',
                        style: GoogleFonts.rubik(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Segmented Tabs: [ تلاوة الورد ] and [ التفسير الميسر ]
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF13251D) : const Color(0xFFF0EBE1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabController,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(11),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              labelColor: Colors.white,
              unselectedLabelColor: isDark ? Colors.white60 : AppColors.textSecondaryLight,
              labelStyle: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
              tabs: const [
                Tab(
                  height: 36,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.volume_up_rounded, size: 16),
                        SizedBox(width: 5),
                        Text('تلاوة الورد'),
                      ],
                    ),
                  ),
                ),
                Tab(
                  height: 36,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.menu_book_rounded, size: 16),
                        SizedBox(width: 5),
                        Text('التفسير الميسر'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildAudioPlayerTab(isDark),
                _buildTafseerTab(isDark),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Bottom Record Progress Button
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                widget.onCompletedAsListener();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.check_circle_rounded, size: 19),
              label: Text(
                'تسجيل إتمام الورد كمستمع',
                style: GoogleFonts.rubik(fontSize: 13.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioPlayerTab(bool isDark) {
    final AyahItem? currentAyah = _allAyahs.isNotEmpty ? _allAyahs[_currentAyahIndex] : null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Reciter & Speed Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Reciter button
              Flexible(
                child: InkWell(
                  onTap: () => _showReciterPicker(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF13251D) : const Color(0xFFF3ECE0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.white12 : const Color(0xFFE2D8C6),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.record_voice_over_rounded, color: AppColors.primary, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _selectedReciter.name,
                            style: GoogleFonts.rubik(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey, size: 16),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Playback Speed Chips
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [1.0, 1.25, 1.5].map((speed) {
                  final isSelected = _playbackSpeed == speed;
                  return GestureDetector(
                    onTap: () => _setPlaybackSpeed(speed),
                    child: Container(
                      margin: const EdgeInsets.only(right: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${speed}x',
                        style: GoogleFonts.rubik(
                          fontSize: 10.5,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Current Ayah Box (High contrast, beautiful calligraphy)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF132B20) : const Color(0xFFF7F4EE),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? Colors.white12 : const Color(0xFFE2D8C6),
                width: 0.8,
              ),
            ),
            child: _isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                : Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'سورة ${currentAyah?.surahName ?? ""}',
                            style: GoogleFonts.amiri(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'صفحة ${currentAyah?.page ?? widget.startPage}',
                              style: GoogleFonts.rubik(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        currentAyah?.text ?? '',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.amiri(
                          fontSize: 19.5,
                          height: 2.0,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF1B2E24),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'الآية ${currentAyah?.numberInSurah ?? 0} • (${_currentAyahIndex + 1} من ${_allAyahs.length})',
                        style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),

          // Big Accessible Audio Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 34,
                icon: const Icon(Icons.skip_previous_rounded, color: AppColors.primary),
                tooltip: 'الآية السابقة',
                onPressed: _playPrevious,
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              IconButton(
                iconSize: 34,
                icon: const Icon(Icons.skip_next_rounded, color: AppColors.primary),
                tooltip: 'الآية التالية',
                onPressed: _playNext,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Seamless Cache Indicator Badge
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded, size: 13, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(
                    'تلاوة متصلة وسلسة مجهزة بالكامل في الذاكرة السريعة',
                    style: GoogleFonts.rubik(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTafseerTab(bool isDark) {
    if (_allAyahs.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: _allAyahs.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final ayah = _allAyahs[index];
        final isCurrentPlaying = _currentAyahIndex == index;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isCurrentPlaying
                ? AppColors.primary.withValues(alpha: 0.12)
                : (isDark ? const Color(0xFF13251D) : const Color(0xFFF7F4EE)),
            borderRadius: BorderRadius.circular(16),
            border: isCurrentPlaying
                ? Border.all(color: AppColors.accent, width: 1.2)
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Surah, Ayah Number & Quick Listen Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${ayah.surahName} • آية ${ayah.numberInSurah}',
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'ص ${ayah.page}',
                        style: GoogleFonts.rubik(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () {
                      _playAyahAtIndex(index);
                      _tabController.animateTo(0);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isCurrentPlaying && _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            'استمع',
                            style: GoogleFonts.rubik(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Quranic Text
              Text(
                ayah.text,
                textDirection: TextDirection.rtl,
                style: GoogleFonts.amiri(
                  fontSize: 17,
                  height: 1.9,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF162B20),
                ),
              ),
              const SizedBox(height: 8),

              // Tafseer Al-Muyassar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black.withValues(alpha: 0.25) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? Colors.white10 : const Color(0xFFE2D8C6),
                    width: 0.6,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.lightbulb_outline_rounded, size: 13, color: AppColors.goldBonus),
                        const SizedBox(width: 4),
                        Text(
                          'التفسير الميسر:',
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.goldBonus,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ayah.tafsir.isNotEmpty ? ayah.tafsir : 'تأمل في معاني الآية الكريمة واقرأها بتدبر وخشوع.',
                      textDirection: TextDirection.rtl,
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        height: 1.6,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Minimal High-Contrast Driving HUD mode
  Widget _buildDrivingHUD(BuildContext context) {
    final AyahItem? currentAyah = _allAyahs.isNotEmpty ? _allAyahs[_currentAyahIndex] : null;

    return Container(
      color: Colors.black,
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top HUD Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.directions_car_filled_rounded, color: AppColors.accent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'وضع القيادة الآمن',
                    style: GoogleFonts.rubik(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close_fullscreen_rounded, color: Colors.white70, size: 22),
                onPressed: () => setState(() => _isDrivingMode = false),
                tooltip: 'العودة للوضع الطبيعي',
              ),
            ],
          ),

          // Central Massive Text
          Column(
            children: [
              Text(
                'سورة ${currentAyah?.surahName ?? ""}',
                style: GoogleFonts.amiri(fontSize: 26, color: AppColors.accent, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              Text(
                currentAyah?.text ?? '',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  height: 2.1,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'الآية ${currentAyah?.numberInSurah ?? 0} • ${_selectedReciter.name}',
                style: GoogleFonts.rubik(fontSize: 13, color: Colors.white54),
              ),
            ],
          ),

          // Huge Car Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                iconSize: 52,
                icon: const Icon(Icons.skip_previous_rounded, color: Colors.white70),
                onPressed: _playPrevious,
              ),
              GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: AppColors.primary,
                    size: 52,
                  ),
                ),
              ),
              IconButton(
                iconSize: 52,
                icon: const Icon(Icons.skip_next_rounded, color: Colors.white70),
                onPressed: _playNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
