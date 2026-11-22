import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../../quran/presentation/services/quran_audio_service.dart';

/// Transit & Mobility Listening Mode
///
/// Designed for commuting, walking, or driving. Streams authentic recitation
/// by Sheikh Yasser Al-Dossari for today's target pages with large, accessible
/// controls, and allows recording completion as a listener.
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

class _TransitModeSheetState extends State<TransitModeSheet> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<AyahItem> _allAyahs = [];
  bool _isLoading = true;
  int _currentAyahIndex = 0;
  bool _isPlaying = false;

  StreamSubscription? _completeSub;
  StreamSubscription? _stateSub;

  @override
  void initState() {
    super.initState();
    _initAudioListeners();
    _loadPagesAyahs();
  }

  void _initAudioListeners() {
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
      _playNext();
    });

    _stateSub = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() => _isPlaying = (state == PlayerState.playing));
      }
    });
  }

  Future<void> _loadPagesAyahs() async {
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
      if (_allAyahs.isNotEmpty) {
        _playAyahAtIndex(0);
      }
    }
  }

  Future<void> _playAyahAtIndex(int index) async {
    if (index < 0 || index >= _allAyahs.length) {
      if (mounted) setState(() => _isPlaying = false);
      return;
    }

    _currentAyahIndex = index;
    final ayah = _allAyahs[index];
    final surah = QuranDataSource.getSurahForPage(ayah.page);
    final sNum = ayah.surahNumber ?? surah.number;
    final aNum = ayah.numberInSurah;

    final url = QuranAudioService.getAyahAudioUrl(
      subfolder: 'Yasser_Ad-Dussary_128kbps',
      surahNumber: sNum,
      ayahNumber: aNum,
    );

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(url));
      if (mounted) setState(() => _isPlaying = true);
    } catch (_) {
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  void _togglePlayPause() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
      if (mounted) setState(() => _isPlaying = false);
    } else {
      if (_audioPlayer.state == PlayerState.paused) {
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
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  void _playPrevious() {
    if (_currentAyahIndex > 0) {
      _playAyahAtIndex(_currentAyahIndex - 1);
    }
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _stateSub?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final AyahItem? currentAyah = _allAyahs.isNotEmpty ? _allAyahs[_currentAyahIndex] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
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
          const SizedBox(height: 16),

          // Top Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_car_filled_rounded, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'وضع المواصلات والاستماع للورد',
                      style: GoogleFonts.rubik(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'تلاوة الصفحات (${widget.startPage} إلى ${widget.endPage}) • الشيخ ياسر الدوسري',
                      style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Current Ayah Display Box (Large & High Contrast for mobility)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: _isLoading
                ? const Center(child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ))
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
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'صفحة ${currentAyah?.page ?? widget.startPage}',
                              style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        currentAyah?.text ?? '',
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.amiri(
                          fontSize: 19,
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
          const SizedBox(height: 20),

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
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 38,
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
          const SizedBox(height: 22),

          // Completion Button
          SizedBox(
            height: 48,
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
              icon: const Icon(Icons.check_circle_rounded, size: 20),
              label: Text(
                'تسجيل إتمام الورد كمستمع',
                style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
