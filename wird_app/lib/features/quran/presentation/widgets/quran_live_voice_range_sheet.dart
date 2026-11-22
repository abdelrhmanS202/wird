import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';
import '../../../hifz/presentation/widgets/live_quran_recitation_sheet.dart';
import '../../data/datasources/quran_data_source.dart';
import '../../data/models/quran_models.dart';

class QuranLiveVoiceRangeSheet extends StatefulWidget {
  final int pageNumber;
  final SurahInfo initialSurah;
  final void Function(int surahNumber, int fromAyah, int toAyah)? onStartOnMushaf;

  const QuranLiveVoiceRangeSheet({
    super.key,
    required this.pageNumber,
    required this.initialSurah,
    this.onStartOnMushaf,
  });

  static void show(
    BuildContext context, {
    required int pageNumber,
    required SurahInfo initialSurah,
    void Function(int surahNumber, int fromAyah, int toAyah)? onStartOnMushaf,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuranLiveVoiceRangeSheet(
        pageNumber: pageNumber,
        initialSurah: initialSurah,
        onStartOnMushaf: onStartOnMushaf,
      ),
    );
  }

  @override
  State<QuranLiveVoiceRangeSheet> createState() => _QuranLiveVoiceRangeSheetState();
}

class _QuranLiveVoiceRangeSheetState extends State<QuranLiveVoiceRangeSheet> {
  late SurahInfo _selectedSurah;
  late int _fromAyah;
  late int _toAyah;

  @override
  void initState() {
    super.initState();
    _selectedSurah = widget.initialSurah;

    // Detect ayahs on current page belonging to this surah
    final pageAyahs = QuranDataSource.getAyahsForPage(widget.pageNumber)
        .where((a) => (a.surahNumber ?? _selectedSurah.number) == _selectedSurah.number)
        .toList();

    if (pageAyahs.isNotEmpty) {
      _fromAyah = pageAyahs.first.numberInSurah;
      _toAyah = pageAyahs.last.numberInSurah;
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

  void _startLiveVoiceRecitation() {
    final from = _fromAyah.clamp(1, _selectedSurah.ayahCount);
    final to = _toAyah.clamp(from, _selectedSurah.ayahCount);
    final sNum = _selectedSurah.number;
    final sName = _selectedSurah.name;

    Navigator.pop(context);

    if (widget.onStartOnMushaf != null) {
      widget.onStartOnMushaf!(sNum, from, to);
      return;
    }

    final parentContext = Navigator.of(context, rootNavigator: true).context;
    LiveQuranRecitationSheet.show(
      parentContext,
      surahNumber: sNum,
      surahName: sName,
      startAyah: from,
      endAyah: to,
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
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(Icons.mic_rounded, color: AppColors.accent, size: 22.sp),
                  ),
                  UIUtils.hSpace12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'التسميع المباشر بالميكروفون',
                          style: GoogleFonts.rubik(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: primaryTextColor,
                          ),
                        ),
                        Text(
                          'حدد الآيات واقرأ بصوتك للتحقق التلقائي',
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
                          'نطاق الآيات المستهدفة للتسميع:',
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

              // Instructions Chip
              Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18.sp),
                    UIUtils.hSpace10,
                    Expanded(
                      child: Text(
                        'ستظهر الآيات محجوبة، وعند تلاوتك الصحيحة بصوتك ستنكشف الكلمات تلقائياً كلمة بكلمة.',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5.sp,
                          color: AppColors.primary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              UIUtils.vSpace18,

              // Start Recitation Button
              ElevatedButton.icon(
                onPressed: _startLiveVoiceRecitation,
                icon: Icon(Icons.mic_rounded, size: 24.sp),
                label: Text(
                  'بدء التسميع بالمايك الآن',
                  style: GoogleFonts.rubik(fontSize: 15.sp, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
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
