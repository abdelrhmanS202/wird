import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';

/// Top Target & Dynamic Progress Tracking Bar (Under daily quota as requested)
class QuranTopTargetBar extends StatelessWidget {
  final int sessionStartPage;
  final int sessionEndTargetPage;
  final int sessionTargetUnits;
  final Set<int> verifiedPages;
  final bool isWirdCompletedInitially;
  final bool isDark;

  const QuranTopTargetBar({
    super.key,
    required this.sessionStartPage,
    required this.sessionEndTargetPage,
    required this.sessionTargetUnits,
    required this.verifiedPages,
    required this.isWirdCompletedInitially,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (sessionTargetUnits <= 0) return const SizedBox.shrink();

    final int totalUnits = sessionTargetUnits;
    final int verifiedTargetCount = isWirdCompletedInitially
        ? totalUnits
        : [for (int p = sessionStartPage; p <= sessionEndTargetPage; p++) p]
            .where((p) => verifiedPages.contains(p))
            .length;

    final double progress = totalUnits > 0 ? (verifiedTargetCount / totalUnits).clamp(0.0, 1.0) : 0.0;
    final bool isCompleted = isWirdCompletedInitially || verifiedTargetCount >= totalUnits;

    // Gray track color filling up to Rich Dark Green when completed
    final Color trackColor = isDark ? const Color(0xFF1E3529) : const Color(0xFFE2DDD5);
    final Color filledColor = isCompleted
        ? (isDark ? const Color(0xFF28A745) : const Color(0xFF0F5132))
        : AppColors.accent;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      decoration: BoxDecoration(
        color: isCompleted
            ? (isDark ? const Color(0xFF132B1E) : const Color(0xFFEDF7ED))
            : (isDark ? const Color(0xFF16251D) : const Color(0xFFF7F4EE)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCompleted ? Icons.check_circle_rounded : Icons.menu_book_rounded,
                    color: isCompleted
                        ? (isDark ? const Color(0xFF48D18C) : const Color(0xFF0F5132))
                        : AppColors.accent,
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'الورد: ص $sessionStartPage - $sessionEndTargetPage',
                    style: GoogleFonts.rubik(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isCompleted
                          ? (isDark ? const Color(0xFF48D18C) : const Color(0xFF0F5132))
                          : (isDark ? AppColors.textPrimaryDark : AppColors.primary),
                    ),
                  ),
                ],
              ),
              Text(
                'مكتمل $verifiedTargetCount / $totalUnits ص بتدبر',
                style: GoogleFonts.rubik(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isCompleted
                      ? (isDark ? const Color(0xFF48D18C) : const Color(0xFF0F5132))
                      : AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: progress),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              builder: (context, animatedValue, _) {
                return LinearProgressIndicator(
                  value: animatedValue,
                  minHeight: 3.5,
                  backgroundColor: trackColor,
                  valueColor: AlwaysStoppedAnimation<Color>(filledColor),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Active Hifz Banner if user is currently on this Surah/Ayah's page
class QuranActiveHifzBanner extends StatelessWidget {
  final HifzPlanEntity activeHifz;
  final bool isMushafMicActive;
  final VoidCallback onToggleMic;
  final VoidCallback onStartTargetedVoice;

  const QuranActiveHifzBanner({
    super.key,
    required this.activeHifz,
    required this.isMushafMicActive,
    required this.onToggleMic,
    required this.onStartTargetedVoice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.psychology_rounded, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'ورد الحفظ: سورة ${activeHifz.surahName} (${activeHifz.startAyah}-${activeHifz.endAyah})',
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton.icon(
            onPressed: isMushafMicActive ? onToggleMic : onStartTargetedVoice,
            icon: Icon(
              isMushafMicActive ? Icons.mic_rounded : Icons.mic_none_rounded,
              size: 14,
              color: isMushafMicActive ? AppColors.accent : AppColors.primary,
            ),
            label: Text(
              isMushafMicActive ? 'إيقاف التسميع' : 'تسميع صوتي',
              style: GoogleFonts.rubik(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isMushafMicActive ? AppColors.accent : AppColors.primary,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
    );
  }
}
