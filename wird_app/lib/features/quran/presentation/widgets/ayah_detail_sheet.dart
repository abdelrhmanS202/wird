import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_audio_service.dart';
import '../utils/tajweed_engine.dart';
import 'islamic_ayah_marker.dart';
import 'quran_appearance_sheet.dart';

class AyahDetailSheet extends StatefulWidget {
  final AyahItem ayah;
  final bool isTajweedEnabled;

  const AyahDetailSheet({
    super.key,
    required this.ayah,
    this.isTajweedEnabled = true,
  });

  static void show(BuildContext context, AyahItem ayah, {bool isTajweedEnabled = true}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AyahDetailSheet(
        ayah: ayah,
        isTajweedEnabled: isTajweedEnabled,
      ),
    );
  }

  @override
  State<AyahDetailSheet> createState() => _AyahDetailSheetState();
}

class _AyahDetailSheetState extends State<AyahDetailSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  late ReciterModel _selectedReciter;
  late int _fromAyah;
  late int _toAyah;
  late int _repeatCountPerAyah;
  bool _isLooping = false;
  int _surahTotalAyahs = 7;
  int _surahNumber = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    final controller = QuranAudioController.instance;

    // Find surah info
    final surah = QuranDataSource.surahs.firstWhere(
      (s) => widget.ayah.surahNumber != null
          ? s.number == widget.ayah.surahNumber
          : s.name.trim() == widget.ayah.surahName.trim(),
      orElse: () => QuranDataSource.surahs.first,
    );
    _surahNumber = surah.number;
    _surahTotalAyahs = surah.ayahCount;

    _selectedReciter = controller.selectedReciter;
    _fromAyah = widget.ayah.numberInSurah;
    _toAyah = _surahTotalAyahs;
    _repeatCountPerAyah = controller.repeatCountPerAyah;
    _isLooping = controller.isRangeLoop;

    controller.addListener(_onAudioControllerUpdated);
  }

  void _onAudioControllerUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    QuranAudioController.instance.removeListener(_onAudioControllerUpdated);
    _tabController.dispose();
    super.dispose();
  }

  void _onPlayTapped() {
    final controller = QuranAudioController.instance;
    final isCurrentSurah = controller.currentSurahNumber == _surahNumber;
    final isCurrentAyah = controller.currentAyahNumber == _fromAyah;
    debugPrint(
      '[QuranAudio] AyahDetail._onPlayTapped: surah=$_surahNumber, from=$_fromAyah, to=$_toAyah, isCurrentSurah=$isCurrentSurah, isCurrentAyah=$isCurrentAyah, isPlaying=${controller.isPlaying}',
    );

    if (isCurrentSurah && isCurrentAyah && controller.isPlaying) {
      controller.togglePlayPause();
    } else {
      controller.startPlayback(
        surahNumber: _surahNumber,
        surahName: widget.ayah.surahName,
        fromAyah: _fromAyah,
        toAyah: _toAyah,
        totalAyahs: _surahTotalAyahs,
        reciter: _selectedReciter,
        repeatCount: _repeatCountPerAyah,
        isRangeLoop: _isLooping,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultTextColor = isDark ? AppColors.textPrimaryDark : AppColors.primary;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 48,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_stories_rounded, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'سورة ${widget.ayah.surahName}',
                    style: GoogleFonts.rubik(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  IslamicAyahMarker(number: widget.ayah.numberInSurah, isDark: isDark),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.info_outline_rounded, color: AppColors.accent),
                tooltip: 'دليل ألوان التجويد',
                onPressed: () => QuranAppearanceSheet.showTajweedGuide(context),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Ayah Text Card in Authentic Uthmanic & Tajweed Script
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162B21) : const Color(0xFFFBF6EE),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  ...TajweedEngine.parseAyah(
                    text: widget.ayah.text,
                    defaultColor: defaultTextColor,
                    fontSize: 20,
                    isTajweedEnabled: widget.isTajweedEnabled,
                  ),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: IslamicAyahMarker(
                      number: widget.ayah.numberInSurah,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
          ),
          const SizedBox(height: 14),

          // Tabs: Tafsir & Audio Recitation
          Container(
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TabBar(
              controller: _tabController,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: AppColors.white,
              unselectedLabelColor: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              labelStyle: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
              tabs: const [
                Tab(
                  iconMargin: EdgeInsets.zero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, size: 17),
                      SizedBox(width: 6),
                      Text('التفسير الميسر'),
                    ],
                  ),
                ),
                Tab(
                  iconMargin: EdgeInsets.zero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.record_voice_over_rounded, size: 17),
                      SizedBox(width: 6),
                      Text('الاستماع والقراء'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tab Content Area
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Tafsir Tab
                _buildTafsirTab(isDark),

                // 2. Audio Reciter & Range Tab
                _buildAudioTab(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTafsirTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: AppColors.white, size: 13),
              ),
              const SizedBox(width: 8),
              Text(
                'التفسير الميسر (مجمع الملك فهد):',
                style: GoogleFonts.rubik(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : const Color(0xFFFAF7F2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              widget.ayah.tafsir,
              style: GoogleFonts.rubik(
                fontSize: 14.5,
                height: 1.8,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
              textAlign: TextAlign.justify,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 18),
              const SizedBox(width: 8),
              Text(
                'مصحف مجمع الملك فهد لطباعة المصحف الشريف',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioTab(bool isDark) {
    final controller = QuranAudioController.instance;
    final isPlaying = controller.isPlaying;
    final isLoading = controller.isLoading;
    final currentPlayingAyah = controller.currentAyahNumber ?? _fromAyah;
    final repeatCounter = controller.currentAyahRepeatCounter;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reciter Selection Header
          Text(
            'اختر القارئ:',
            style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.accent),
          ),
          const SizedBox(height: 8),

          // Reciter Dropdown Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.person_rounded, color: AppColors.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ReciterModel>(
                      value: _selectedReciter,
                      isExpanded: true,
                      dropdownColor: isDark ? AppColors.surfaceDark : AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      items: QuranAudioService.availableReciters.map((reciter) {
                        return DropdownMenuItem(
                          value: reciter,
                          child: Text(
                            reciter.name,
                            style: GoogleFonts.rubik(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedReciter = val);
                          controller.setReciter(val);
                          if (isPlaying) {
                            _onPlayTapped();
                          }
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Range Selector: From Ayah X to Ayah Y
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نطاق التلاوة (من الآية إلى الآية):',
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.accent),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    // From Ayah
                    _buildRangeCounter(
                      label: 'من آية',
                      value: _fromAyah,
                      min: 1,
                      max: _toAyah,
                      onChanged: (newVal) {
                        setState(() {
                          _fromAyah = newVal;
                        });
                        controller.setRange(_fromAyah, _toAyah);
                      },
                      isDark: isDark,
                    ),

                    Container(
                      height: 36,
                      width: 1.5,
                      color: Colors.grey.withValues(alpha: 0.2),
                    ),

                    // To Ayah
                    _buildRangeCounter(
                      label: 'إلى آية',
                      value: _toAyah,
                      min: _fromAyah,
                      max: _surahTotalAyahs,
                      onChanged: (newVal) {
                        setState(() {
                          _toAyah = newVal;
                        });
                        controller.setRange(_fromAyah, _toAyah);
                      },
                      isDark: isDark,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Custom Ayah Repeat Count: تكرار كل آية للحفظ
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.repeat_one_rounded, color: AppColors.accent, size: 22),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تكرار كل آية (للحفظ):',
                          style: GoogleFonts.rubik(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                        Text(
                          _repeatCountPerAyah == 1 ? 'تشغيل عادي (مرة واحدة)' : 'تكرار $_repeatCountPerAyah مرات قبل الآية التالية',
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: _repeatCountPerAyah > 1
                          ? () {
                              setState(() => _repeatCountPerAyah--);
                              controller.setRepeatCountPerAyah(_repeatCountPerAyah);
                            }
                          : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: _repeatCountPerAyah > 1 ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.remove,
                          size: 18,
                          color: _repeatCountPerAyah > 1 ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${_repeatCountPerAyah}x',
                        style: GoogleFonts.rubik(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _repeatCountPerAyah < 10
                          ? () {
                              setState(() => _repeatCountPerAyah++);
                              controller.setRepeatCountPerAyah(_repeatCountPerAyah);
                            }
                          : null,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: _repeatCountPerAyah < 10 ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.add,
                          size: 18,
                          color: _repeatCountPerAyah < 10 ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Player Controls & Progress Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E382B) : const Color(0xFFEFF7EE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                // Live Status Row (Fixed Horizontal Overflow with Expanded)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isPlaying
                            ? 'جاري الاستماع للآية ($currentPlayingAyah من $_toAyah)${_repeatCountPerAyah > 1 ? ' • تكرار $repeatCounter/$_repeatCountPerAyah' : ''} • ${_selectedReciter.name}'
                            : (isLoading
                                ? 'جاري تحميل تلاوة ${_selectedReciter.name}...'
                                : 'اضغط للبدء من آية ($_fromAyah) بصوت ${_selectedReciter.name}'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.rubik(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Controls Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Loop Toggle
                    IconButton(
                      icon: Icon(
                        Icons.repeat_rounded,
                        color: _isLooping ? AppColors.accent : Colors.grey,
                      ),
                      tooltip: _isLooping ? 'تكرار النطاق مفعل' : 'تكرار النطاق كاملاً',
                      onPressed: () {
                        setState(() => _isLooping = !_isLooping);
                        controller.toggleRangeLoop();
                      },
                    ),
                    const SizedBox(width: 14),

                    // Play/Pause Big Button with loading indicator
                    GestureDetector(
                      onTap: _onPlayTapped,
                      child: Container(
                        height: 56,
                        width: 56,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Center(
                          child: isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.white),
                                  ),
                                )
                              : Icon(
                                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                  color: AppColors.white,
                                  size: 34,
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Stop Button
                    IconButton(
                      icon: const Icon(Icons.stop_rounded, color: AppColors.error),
                      tooltip: 'إيقاف',
                      onPressed: () => controller.stop(),
                    ),
                  ],
                ),

                // Follow in Mushaf Button (Closes sheet to view highlighted Ayah in real time)
                if (isPlaying) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.menu_book_rounded, size: 16, color: AppColors.accent),
                    label: Text(
                      'متابعة التلاوة في المصحف مباشرة',
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeCounter({
    required String label,
    required int value,
    required int min,
    required int max,
    required Function(int) onChanged,
    required bool isDark,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.rubik(fontSize: 12, color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: value > min ? () => onChanged(value - 1) : null,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: value > min ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.remove,
                  size: 18,
                  color: value > min ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                '$value',
                style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ),
            InkWell(
              onTap: value < max ? () => onChanged(value + 1) : null,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: value < max ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.add,
                  size: 18,
                  color: value < max ? AppColors.primary : Colors.grey.withValues(alpha: 0.4),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
