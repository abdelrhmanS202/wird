import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../../quran/presentation/services/quran_audio_service.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../cubit/hifz_cubit.dart';

class CreateHifzPlanSheet extends StatefulWidget {
  const CreateHifzPlanSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<HifzCubit>()),
          BlocProvider.value(value: context.read<WirdCubit>()),
        ],
        child: const CreateHifzPlanSheet(),
      ),
    );
  }

  @override
  State<CreateHifzPlanSheet> createState() => _CreateHifzPlanSheetState();
}

class _CreateHifzPlanSheetState extends State<CreateHifzPlanSheet> {
  late SurahInfo _selectedSurah;
  int _startAyah = 1;
  int _endAyah = 7;
  int _targetRepeats = 5;
  String _selectedSheikhId = 'minshawy';
  bool _echoPauseEnabled = true;
  final int _echoPauseSeconds = 3;
  bool _createDailyWird = true;

  final TextEditingController _searchController = TextEditingController();
  List<SurahInfo> _filteredSurahs = [];

  @override
  void initState() {
    super.initState();
    _selectedSurah = QuranDataSource.surahs.first; // Al-Fatihah
    _filteredSurahs = QuranDataSource.surahs;
    _updateAyahBounds();
  }

  void _updateAyahBounds() {
    _startAyah = 1;
    _endAyah = _selectedSurah.ayahCount.clamp(1, 10);
  }

  void _filterSurahs(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        _filteredSurahs = QuranDataSource.surahs;
      } else {
        _filteredSurahs = QuranDataSource.surahs
            .where((s) => s.name.contains(query.trim()))
            .toList();
      }
    });
  }

  void _submit() {
    context.read<HifzCubit>().createNewPlan(
          title: 'حفظ ${_selectedSurah.name} ($_startAyah - $_endAyah)',
          surahNumber: _selectedSurah.number,
          surahName: _selectedSurah.name,
          startAyah: _startAyah,
          endAyah: _endAyah,
          targetRepeats: _targetRepeats,
          selectedSheikhId: _selectedSheikhId,
          echoPauseEnabled: _echoPauseEnabled,
          echoPauseSeconds: _echoPauseSeconds,
        );

    if (_createDailyWird) {
      try {
        context.read<WirdCubit>().addNewWird(
              title: 'حفظ سورة ${_selectedSurah.name} ($_startAyah-$_endAyah)',
              type: 'hifz',
              scheduleType: 'fixed_time',
              fixedTime: '18:00',
              targetUnits: _endAyah - _startAyah + 1,
              unitLabel: 'آية',
              frequency: 'daily',
            );
      } catch (_) {}
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم بدء وتثبيت خطة الحفظ المباركة بنجاح',
          style: GoogleFonts.rubik(),
        ),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final totalAyahs = _endAyah - _startAyah + 1;

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      child: Column(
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
          SizedBox(height: 14.h),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.playlist_add_rounded,
                        color: AppColors.primary,
                        size: 20.sp,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تحديد ورد حفظ جديد',
                            style: GoogleFonts.rubik(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: primaryTextColor,
                            ),
                          ),
                          Text(
                            'حدد السورة والآيات ومعدل التكرار مع الشيخ',
                            style: GoogleFonts.rubik(
                              fontSize: 12.sp,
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
          SizedBox(height: 16.h),

          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Choose Surah
                  Text(
                    '1. اختيار السورة الكريمة',
                    style: GoogleFonts.rubik(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Selected Surah Card with trigger to pick
                  InkWell(
                    onTap: () => _showSurahPickerSheet(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${_selectedSurah.number}',
                                  style: GoogleFonts.rubik(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'سورة ${_selectedSurah.name}',
                                    style: GoogleFonts.rubik(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: primaryTextColor,
                                    ),
                                  ),
                                  Text(
                                    '${_selectedSurah.revelationType} - عدد آياتها ${_selectedSurah.ayahCount}',
                                    style: GoogleFonts.rubik(
                                      fontSize: 11.5,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. Ayah Range Picker (From Ayah to Ayah)
                  Text(
                    '2. نطاق الآيات المستهدفة',
                    style: GoogleFonts.rubik(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildAyahCounter(
                                label: 'من الآية',
                                value: _startAyah,
                                min: 1,
                                max: _endAyah,
                                onChanged: (val) {
                                  setState(() {
                                    _startAyah = val;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildAyahCounter(
                                label: 'إلى الآية',
                                value: _endAyah,
                                min: _startAyah,
                                max: _selectedSurah.ayahCount,
                                onChanged: (val) {
                                  setState(() {
                                    _endAyah = val;
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'المجموع: $totalAyahs آيات في هذا الورد',
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. Target Repetitions (تكرار التثبيت)
                  Text(
                    '3. عدد مرات التكرار مع الشيخ',
                    style: GoogleFonts.rubik(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [3, 5, 7, 10, 20].map((count) {
                      final isSelected = _targetRepeats == count;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            onTap: () => setState(() => _targetRepeats = count),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : (isDark
                                        ? AppColors.surfaceVariantDark
                                        : AppColors.surfaceVariant),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$count×',
                                style: GoogleFonts.rubik(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : primaryTextColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // 4. Preferred Sheikh & Echo Interval
                  Text(
                    '4. المقرئ المفضل وفاصل الصمت للترديد',
                    style: GoogleFonts.rubik(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        // Reciter picker
                        DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedSheikhId,
                            isExpanded: true,
                            dropdownColor: surfaceColor,
                            items: QuranAudioService.availableReciters.map((r) {
                              return DropdownMenuItem(
                                value: r.id,
                                child: Text(
                                  r.name,
                                  style: GoogleFonts.rubik(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: primaryTextColor,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (id) {
                              if (id != null) {
                                setState(() => _selectedSheikhId = id);
                              }
                            },
                          ),
                        ),
                        const Divider(height: 18),

                        // Echo pause switch
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'فاصل الصمت لترديد القارئ',
                                  style: GoogleFonts.rubik(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: primaryTextColor,
                                  ),
                                ),
                                Text(
                                  'توقف بعد تلاوة الشيخ لتقرأ الآية بصوتك',
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    color: secondaryTextColor,
                                  ),
                                ),
                              ],
                            ),
                            Switch(
                              value: _echoPauseEnabled,
                              activeTrackColor: AppColors.primary,
                              onChanged: (val) {
                                setState(() => _echoPauseEnabled = val);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 5. Create Daily Wird Toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تثبيت كورد يومي في أورادي',
                                style: GoogleFonts.rubik(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: primaryTextColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'إضافة هذا المقدار لقائمة الأوراد اليومية مع تنبيه الموعد',
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  color: secondaryTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _createDailyWird,
                          activeTrackColor: AppColors.primary,
                          onChanged: (val) => setState(() => _createDailyWird = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Submit Button
          ElevatedButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.check_circle_rounded, size: 20),
            label: Text(
              'تثبيت وبدء خطة الحفظ',
              style: GoogleFonts.rubik(
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAyahCounter({
    required String label,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: value > min ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded, size: 22),
              color: AppColors.primary,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            Text(
              '$value',
              style: GoogleFonts.rubik(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            IconButton(
              onPressed: value < max ? () => onChanged(value + 1) : null,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
              color: AppColors.primary,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ],
    );
  }

  void _showSurahPickerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setPickerState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final surface = isDark ? AppColors.surfaceDark : Colors.white;

            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (q) {
                      _filterSurahs(q);
                      setPickerState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: 'ابحث عن اسم السورة...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: isDark
                          ? AppColors.surfaceVariantDark
                          : AppColors.surfaceVariant,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _filteredSurahs.length,
                      separatorBuilder: (_, index) => const Divider(height: 1),
                      itemBuilder: (context, idx) {
                        final s = _filteredSurahs[idx];
                        return ListTile(
                          title: Text('سورة ${s.name}', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                          subtitle: Text('${s.revelationType} - ${s.ayahCount} آية', style: GoogleFonts.rubik(fontSize: 11)),
                          trailing: Text('جزء ${QuranDataSource.getJuzForPage(s.startPage)}', style: GoogleFonts.rubik(fontSize: 11)),
                          onTap: () {
                            setState(() {
                              _selectedSurah = s;
                              _updateAyahBounds();
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
