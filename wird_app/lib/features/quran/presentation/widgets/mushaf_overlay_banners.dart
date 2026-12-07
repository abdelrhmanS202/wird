import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';

/// Live Voice Recitation Listening Pill (When mic is active directly on Mushaf)
class MushafListeningBanner extends StatelessWidget {
  final bool isDark;
  final bool isRecitationError;
  final String? recitationErrorMessage;
  final String spokenText;
  final bool isDownloadingModel;
  final double downloadProgress;
  final bool isDiscovering;
  final bool isCandidate;

  const MushafListeningBanner({
    super.key,
    required this.isDark,
    required this.isRecitationError,
    required this.recitationErrorMessage,
    required this.spokenText,
    this.isDownloadingModel = false,
    this.downloadProgress = 0.0,
    this.isDiscovering = false,
    this.isCandidate = false,
  });

  @override
  Widget build(BuildContext context) {
    final String displayText;
    if (isDownloadingModel) {
      final pct = (downloadProgress * 100).clamp(0, 100).toInt();
      displayText = 'جاري تحميل نموذج القرآن الذكي (أول مرة فقط): $pct%';
    } else if (isRecitationError && recitationErrorMessage != null) {
      displayText = recitationErrorMessage!;
    } else if (isDiscovering) {
      displayText = spokenText.isNotEmpty
          ? 'جاري البحث عن الآية: "$spokenText"'
          : 'الميكروفون يستمع.. ابدأ بتلاوة أي آية للتعرف عليها تلقائياً';
    } else if (isCandidate && spokenText.isNotEmpty) {
      displayText = 'جاري التثبيت (اقرأ الآية التالية للتأكيد): "$spokenText"';
    } else if (spokenText.isNotEmpty) {
      displayText = 'يستمع: "$spokenText"';
    } else {
      displayText = 'الميكروفون يستمع.. اتلُ الآن كلمة بكلمة';
    }

    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: (isDark ? const Color(0xFF142B1F) : Colors.white).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isRecitationError
                ? AppColors.error
                : AppColors.accent.withValues(alpha: 0.6),
            width: isRecitationError ? 1.6 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (isRecitationError ? Colors.red : Colors.black).withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8.w,
              height: 8.w,
              decoration: BoxDecoration(
                color: isRecitationError ? AppColors.error : AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
            UIUtils.hSpace8,
            Flexible(
              child: Text(
                displayText,
                style: GoogleFonts.rubik(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: isRecitationError
                      ? AppColors.error
                      : (isDark ? AppColors.textPrimaryDark : AppColors.primary),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tamahal (Slow Down) Warning Banner
class TamahalWarningBanner extends StatelessWidget {
  const TamahalWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.speed_rounded, color: AppColors.accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تَمَهَّلْ • ﴿ وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا ﴾',
                  style: GoogleFonts.amiri(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'اقرأ بتؤدة وتدبر ولا تعجل في التمرير.. كتاب الله نزل للتدبر',
                  style: GoogleFonts.rubik(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
