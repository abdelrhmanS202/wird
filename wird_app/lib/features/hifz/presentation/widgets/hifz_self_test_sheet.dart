import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/data/models/quran_models.dart';
import '../../domain/entities/hifz_plan_entity.dart';
import '../cubit/hifz_cubit.dart';

class HifzSelfTestSheet extends StatefulWidget {
  final HifzPlanEntity plan;

  const HifzSelfTestSheet({super.key, required this.plan});

  static Future<void> show(BuildContext context, {required HifzPlanEntity plan}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<HifzCubit>(),
        child: HifzSelfTestSheet(plan: plan),
      ),
    );
  }

  @override
  State<HifzSelfTestSheet> createState() => _HifzSelfTestSheetState();
}

class _HifzSelfTestSheetState extends State<HifzSelfTestSheet> {
  List<AyahItem> _ayahs = [];
  final Set<int> _revealedAyahs = {};
  final Stopwatch _stopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    _loadAyahs();
    _stopwatch.start();
  }

  void _loadAyahs() {
    final list = QuranDataSource.getAyahsRange(
      widget.plan.surahNumber,
      widget.plan.startAyah,
      widget.plan.endAyah,
    );

    if (list.isNotEmpty) {
      _ayahs = list;
    } else {
      _ayahs = List.generate(
        widget.plan.totalAyahs,
        (i) => AyahItem(
          number: widget.plan.startAyah + i,
          numberInSurah: widget.plan.startAyah + i,
          surahNumber: widget.plan.surahNumber,
          text: 'الآية رقم ${widget.plan.startAyah + i} من سورة ${widget.plan.surahName}',
          page: 1,
          juz: 1,
          surahName: widget.plan.surahName,
          tafsir: '',
        ),
      );
    }
  }

  void _toggleRevealAyah(int ayahNumber) {
    setState(() {
      if (_revealedAyahs.contains(ayahNumber)) {
        _revealedAyahs.remove(ayahNumber);
      } else {
        _revealedAyahs.add(ayahNumber);
      }
    });
  }

  void _toggleRevealAll() {
    setState(() {
      if (_revealedAyahs.length == _ayahs.length) {
        _revealedAyahs.clear();
      } else {
        _revealedAyahs.addAll(_ayahs.map((a) => a.numberInSurah));
      }
    });
  }

  void _submitScore(int score, String label) {
    _stopwatch.stop();
    final duration = _stopwatch.elapsed.inSeconds;

    context.read<HifzCubit>().recordSession(
          planId: widget.plan.id,
          sessionType: 'self_test',
          repetitionsCompleted: 1,
          durationSeconds: duration,
          testScore: score,
        );

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم تسجيل نتيجة الاختبار بنجاح ($label)',
          style: GoogleFonts.rubik(),
        ),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  void dispose() {
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : Colors.white;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.spellcheck_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'اختبار التسميع الذاتي وحجب الآيات',
                        style: GoogleFonts.rubik(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                      ),
                      Text(
                        'سمّع غيباً ثم اضغط على الآية للتحقق من حفظك',
                        style: GoogleFonts.rubik(
                          fontSize: 12,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
                color: secondaryTextColor,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Quick actions bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'المكشوف: ${_revealedAyahs.length} من ${_ayahs.length}',
                  style: GoogleFonts.rubik(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _toggleRevealAll,
                icon: Icon(
                  _revealedAyahs.length == _ayahs.length
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 16,
                ),
                label: Text(
                  _revealedAyahs.length == _ayahs.length
                      ? 'إخفاء الكل'
                      : 'كشف الكل للتحقق',
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Ayahs List with Concealment / Blur Effect
          Expanded(
            child: ListView.separated(
              itemCount: _ayahs.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final ayah = _ayahs[index];
                final isRevealed = _revealedAyahs.contains(ayah.numberInSurah);

                return InkWell(
                  onTap: () => _toggleRevealAyah(ayah.numberInSurah),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'الآية ${ayah.numberInSurah}',
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            Icon(
                              isRevealed
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_rounded,
                              size: 16,
                              color: isRevealed ? AppColors.primary : Colors.grey,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Blurred or revealed text
                        if (isRevealed)
                          Text(
                            ayah.text,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              height: 1.8,
                              color: primaryTextColor,
                            ),
                          )
                        else
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: Text(
                                ayah.text,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.amiri(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  height: 1.8,
                                  color: primaryTextColor.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Self-Evaluation Title
          Text(
            'تقييم إتقان التسميع:',
            style: GoogleFonts.rubik(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: primaryTextColor,
            ),
          ),
          const SizedBox(height: 8),

          // 3 Evaluation Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _submitScore(100, 'متقن تماماً'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'متقن تماماً (100%)',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _submitScore(80, 'جيد مع تردد'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'جيد بتردد (80%)',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _submitScore(50, 'يحتاج تثبيت'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.withValues(alpha: 0.15),
                    foregroundColor: primaryTextColor,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'يحتاج تثبيت (50%)',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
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
