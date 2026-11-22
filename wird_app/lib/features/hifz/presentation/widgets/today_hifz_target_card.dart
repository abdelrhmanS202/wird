import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../domain/entities/hifz_plan_entity.dart';

class TodayHifzTargetCard extends StatelessWidget {
  final HifzPlanEntity plan;
  final VoidCallback onStartLiveVoiceRecitation;
  final VoidCallback onOpenInMushaf;
  final VoidCallback onStartSheikhRepetition;
  final VoidCallback onStartSelfTest;
  final VoidCallback onCustomizePlan;
  final VoidCallback onPinToDailyWirds;
  final bool isPinnedToWirds;

  const TodayHifzTargetCard({
    super.key,
    required this.plan,
    required this.onStartLiveVoiceRecitation,
    required this.onOpenInMushaf,
    required this.onStartSheikhRepetition,
    required this.onStartSelfTest,
    required this.onCustomizePlan,
    required this.onPinToDailyWirds,
    this.isPinnedToWirds = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant;
    final primaryTextColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final progressPct = (plan.progressPercentage * 100).toInt();
    final startPage = QuranDataSource.getPageForSurahAndAyah(
      plan.surahNumber,
      plan.startAyah,
    );
    final endPage = QuranDataSource.getPageForSurahAndAyah(
      plan.surahNumber,
      plan.endAyah,
    );

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(20.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header: Badge & Target Type + Customize
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.psychology_rounded,
                          size: 16.sp,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6.w),
                        Flexible(
                          child: Text(
                            'ورد الحفظ والمراجعة المستهدف',
                            style: GoogleFonts.rubik(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              InkWell(
                onTap: onCustomizePlan,
                borderRadius: BorderRadius.circular(8.r),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 15.sp,
                        color: secondaryTextColor,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        'تعديل الورد',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5.sp,
                          color: secondaryTextColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          // 2. Surah & Ayah Range Container
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'سورة ${plan.surahName}',
                        style: GoogleFonts.amiri(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: primaryTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${plan.totalAyahs} آيات مقصودة',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Range details
                Row(
                  children: [
                    _buildAyahPill(
                      label: 'من الآية',
                      number: plan.startAyah,
                      isDark: isDark,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(1),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 14,
                                color: AppColors.primary.withValues(alpha: 0.6),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 2,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(1),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _buildAyahPill(
                      label: 'إلى الآية',
                      number: plan.endAyah,
                      isDark: isDark,
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                // Mushaf Page range indicator
                Row(
                  children: [
                    Icon(Icons.menu_book_rounded, size: 14, color: secondaryTextColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        startPage == endPage
                            ? 'موضع الحفظ: صفحة $startPage في المصحف'
                            : 'موضع الحفظ: من صفحة $startPage إلى صفحة $endPage',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5,
                          color: secondaryTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Repetition & Progress Tracker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.repeat_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'تكرار التثبيت المنجز:',
                              style: GoogleFonts.rubik(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: secondaryTextColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${plan.completedRepeats} من ${plan.targetRepeats} ($progressPct%)',
                      style: GoogleFonts.rubik(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: plan.progressPercentage.clamp(0.0, 1.0),
                    backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Pin to Daily Wirds Action Banner
          InkWell(
            onTap: onPinToDailyWirds,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isPinnedToWirds
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    isPinnedToWirds ? Icons.bookmark_added_rounded : Icons.add_task_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPinnedToWirds
                            ? 'مثبت في أورادي اليومية'
                            : 'تثبيت هذا الورد في قائمة أورادي اليومية',
                          style: GoogleFonts.rubik(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          isPinnedToWirds
                            ? 'يتم تذكيرك به يومياً ضمن مواعيد الأوراد'
                            : 'اضغط هنا لجدولته كتنبيه وورد يومي مع الصلاة',
                          style: GoogleFonts.rubik(
                            fontSize: 10.5,
                            color: secondaryTextColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isPinnedToWirds ? Icons.check_circle_rounded : Icons.chevron_left_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 5. Main Primary Actions:
          // Action 1: Live Voice Recitation with Mic (Tarteel-style word-by-word)
          ElevatedButton.icon(
            onPressed: onStartLiveVoiceRecitation,
            icon: const Icon(Icons.mic_rounded, size: 20),
            label: Text(
              'تسميع صوتي مباشر بالميكروفون (كشف الآيات كترتيل)',
              style: GoogleFonts.rubik(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Action 2 & 3: Open in Mushaf & Sheikh Repetition Player
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onOpenInMushaf,
                  icon: const Icon(Icons.menu_book_rounded, size: 16),
                  label: Text(
                    'فتح في المصحف',
                    style: GoogleFonts.rubik(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onStartSheikhRepetition,
                  icon: const Icon(Icons.headset_rounded, size: 16),
                  label: Text(
                    'تكرار مع الشيخ',
                    style: GoogleFonts.rubik(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAyahPill({
    required String label,
    required int number,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.cardDark
            : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.rubik(
              fontSize: 10.5,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'الآية $number',
            style: GoogleFonts.rubik(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
