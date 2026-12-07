import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_audio_service.dart';

class QuranPlaybackRangeSheet extends StatefulWidget {
  final int pageNumber;
  final SurahInfo initialSurah;

  const QuranPlaybackRangeSheet({
    super.key,
    required this.pageNumber,
    required this.initialSurah,
  });

  static void show(
    BuildContext context, {
    required int pageNumber,
    required SurahInfo initialSurah,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuranPlaybackRangeSheet(
        pageNumber: pageNumber,
        initialSurah: initialSurah,
      ),
    );
  }

  @override
  State<QuranPlaybackRangeSheet> createState() => _QuranPlaybackRangeSheetState();
}

class _QuranPlaybackRangeSheetState extends State<QuranPlaybackRangeSheet> {
  late SurahInfo _selectedSurah;
  late int _fromAyah;
  late int _toAyah;
  late ReciterModel _selectedReciter;
  final int _repeatCount = 1;
  final bool _isRangeLoop = false;

  @override
  void initState() {
    super.initState();
    _selectedSurah = widget.initialSurah;
    _selectedReciter = QuranAudioController.instance.selectedReciter;

    // Detect ayahs on current page belonging to this surah
    final pageAyahs = QuranDataSource.getAyahsForPage(widget.pageNumber)
        .where((a) => (a.surahNumber ?? _selectedSurah.number) == _selectedSurah.number)
        .toList();

    if (pageAyahs.isNotEmpty) {
      _fromAyah = pageAyahs.first.numberInSurah;
      _toAyah = _selectedSurah.ayahCount;
    } else {
      _fromAyah = 1;
      _toAyah = _selectedSurah.ayahCount;
    }
  }

  void _onSurahChanged(SurahInfo surah) {
    setState(() {
      _selectedSurah = surah;
      _fromAyah = 1;
      _toAyah = surah.ayahCount;
    });
  }

  void _setPageRange() {
    final pageAyahs = QuranDataSource.getAyahsForPage(widget.pageNumber)
        .where((a) => (a.surahNumber ?? _selectedSurah.number) == _selectedSurah.number)
        .toList();

    if (pageAyahs.isNotEmpty) {
      setState(() {
        _fromAyah = pageAyahs.first.numberInSurah;
        _toAyah = pageAyahs.last.numberInSurah;
      });
    }
  }

  void _setFullSurahRange() {
    setState(() {
      _fromAyah = 1;
      _toAyah = _selectedSurah.ayahCount;
    });
  }

  Future<void> _startListening() async {
    final from = _fromAyah.clamp(1, _selectedSurah.ayahCount);
    final to = _toAyah.clamp(from, _selectedSurah.ayahCount);
    debugPrint(
      '[QuranAudio] RangeSheet._startListening: surah=${_selectedSurah.number} (${_selectedSurah.name}), from=$from, to=$to, total=${_selectedSurah.ayahCount}, reciter=${_selectedReciter.id} (${_selectedReciter.subfolder})',
    );

    Navigator.pop(context);

    await QuranAudioController.instance.startPlayback(
      surahNumber: _selectedSurah.number,
      surahName: _selectedSurah.name,
      fromAyah: from,
      toAyah: to,
      totalAyahs: _selectedSurah.ayahCount,
      reciter: _selectedReciter,
      repeatCount: _repeatCount,
      isRangeLoop: _isRangeLoop,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final cardBg = isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 25,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 44.w,
                  height: 4.5.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(3.r),
                  ),
                ),
              ),
              UIUtils.vSpace12,

              // Header
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(9.r),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(Icons.headphones_rounded, color: AppColors.primary, size: 22.sp),
                  ),
                  UIUtils.hSpace12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تلاوة واستماع القرآن الكريم',
                          style: GoogleFonts.rubik(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor,
                          ),
                        ),
                        Text(
                          'حدد نطاق الآيات والقارئ للبدء مباشرة',
                          style: GoogleFonts.rubik(
                            fontSize: 12.sp,
                            color: secondaryTextColor,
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
              UIUtils.vSpace16,

              // Surah Selector Dropdown
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 20.sp),
                    UIUtils.hSpace10,
                    Text(
                      'السورة:',
                      style: GoogleFonts.rubik(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: secondaryTextColor,
                      ),
                    ),
                    UIUtils.hSpace8,
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<SurahInfo>(
                          value: _selectedSurah,
                          isExpanded: true,
                          dropdownColor: surfaceColor,
                          items: QuranDataSource.surahs.map((s) {
                            return DropdownMenuItem<SurahInfo>(
                              value: s,
                              child: Text(
                                '${s.number}. سورة ${s.name} (${s.ayahCount} آية)',
                                style: GoogleFonts.rubik(
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.bold,
                                  color: primaryTextColor,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) _onSurahChanged(val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              UIUtils.vSpace12,

              // Quick Range Shortcuts
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _setPageRange,
                      icon: Icon(Icons.auto_stories_rounded, size: 15.sp),
                      label: Text(
                        'آيات الصفحة الحالية',
                        style: GoogleFonts.rubik(fontSize: 11.5.sp, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                      ),
                    ),
                  ),
                  UIUtils.hSpace8,
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _setFullSurahRange,
                      icon: Icon(Icons.all_inclusive_rounded, size: 15.sp),
                      label: Text(
                        'السورة كاملة',
                        style: GoogleFonts.rubik(fontSize: 11.5.sp, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                      ),
                    ),
                  ),
                ],
              ),
              UIUtils.vSpace14,

              // Ayah Range Pickers (From Ayah -> To Ayah)
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'نطاق الآيات المستهدفة:',
                          style: GoogleFonts.rubik(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor,
                          ),
                        ),
                        Text(
                          '${_toAyah - _fromAyah + 1} آيات',
                          style: GoogleFonts.rubik(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    UIUtils.vSpace12,
                    Row(
                      children: [
                        // From Ayah
                        Expanded(
                          child: _buildNumberCounter(
                            label: 'من آية',
                            value: _fromAyah,
                            min: 1,
                            max: _toAyah,
                            onChanged: (val) => setState(() => _fromAyah = val),
                            isDark: isDark,
                          ),
                        ),
                        UIUtils.hSpace12,
                        Icon(Icons.arrow_back_rounded, color: AppColors.primary, size: 18.sp),
                        UIUtils.hSpace12,
                        // To Ayah
                        Expanded(
                          child: _buildNumberCounter(
                            label: 'إلى آية',
                            value: _toAyah,
                            min: _fromAyah,
                            max: _selectedSurah.ayahCount,
                            onChanged: (val) => setState(() => _toAyah = val),
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              UIUtils.vSpace14,

              // Reciter Selector
              Text(
                'اختر القارئ:',
                style: GoogleFonts.rubik(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
              UIUtils.vSpace8,
              SizedBox(
                height: 44.h,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: QuranAudioService.availableReciters.length,
                  separatorBuilder: (context, index) => SizedBox(width: 8.w),
                  itemBuilder: (context, index) {
                    final reciter = QuranAudioService.availableReciters[index];
                    final isSelected = reciter.id == _selectedReciter.id;
                    return ChoiceChip(
                      label: Text(
                        reciter.name,
                        style: GoogleFonts.rubik(
                          fontSize: 12.sp,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected ? Colors.white : primaryTextColor,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: cardBg,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedReciter = reciter);
                      },
                    );
                  },
                ),
              ),
              UIUtils.vSpace18,

              // Start Playback Button
              ElevatedButton.icon(
                onPressed: _startListening,
                icon: Icon(Icons.play_arrow_rounded, size: 24.sp),
                label: Text(
                  'بدء الاستماع الآن',
                  style: GoogleFonts.rubik(fontSize: 15.sp, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
                  elevation: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberCounter({
    required String label,
    required int value,
    required int min,
    required int max,
    required Function(int) onChanged,
    required bool isDark,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: GoogleFonts.rubik(
              fontSize: 11.sp,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          UIUtils.vSpace4,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: value > min ? () => onChanged(value - 1) : null,
                borderRadius: BorderRadius.circular(8.r),
                child: Container(
                  padding: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    color: value > min ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.remove_rounded,
                    size: 16.sp,
                    color: value > min ? AppColors.primary : Colors.grey,
                  ),
                ),
              ),
              Text(
                '$value',
                style: GoogleFonts.rubik(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              InkWell(
                onTap: value < max ? () => onChanged(value + 1) : null,
                borderRadius: BorderRadius.circular(8.r),
                child: Container(
                  padding: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    color: value < max ? AppColors.primary.withValues(alpha: 0.1) : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.add_rounded,
                    size: 16.sp,
                    color: value < max ? AppColors.primary : Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
