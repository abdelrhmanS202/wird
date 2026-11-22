import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

class BonusCelebrationDialog extends StatelessWidget {
  final int bonusPages;

  const BonusCelebrationDialog({super.key, required this.bonusPages});

  static Future<void> show(BuildContext context, int bonusPages) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => BonusCelebrationDialog(bonusPages: bonusPages),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Gold / Bonus Icon Badge
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.goldBonus,
                size: 54,
              ),
            ),
            const SizedBox(height: 20),
            // Congratulatory Title
            Text(
              'برافو عليك! ثبّتك الله ✨',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 10),
            // Message
            Text(
              'ما شاء الله، قرأت اليوم $bonusPages صفحة إضافية كبونص فوق وردك اليومي!',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 15,
                height: 1.5,
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'تم تعديل موعد الختمة وورد الغد تلقائياً 🎯',
                style: GoogleFonts.rubik(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Confirmation Button (Solid, No Outline)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text('الحمد لله، استمر', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
