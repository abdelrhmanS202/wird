import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

class WirdCelebrationDialog extends StatelessWidget {
  final String title;
  final int fromPage;
  final int toPage;
  final int targetPages;
  final int nextStartPage;
  final int totalQuranPages;
  final int bonusPages;
  final bool isExtraReading;

  const WirdCelebrationDialog({
    super.key,
    required this.title,
    required this.fromPage,
    required this.toPage,
    required this.targetPages,
    required this.nextStartPage,
    this.totalQuranPages = 604,
    this.bonusPages = 0,
    this.isExtraReading = false,
  });

  static void show(
    BuildContext context, {
    required String title,
    required int fromPage,
    required int toPage,
    required int targetPages,
    required int nextStartPage,
    int bonusPages = 0,
    bool isExtraReading = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => WirdCelebrationDialog(
        title: title,
        fromPage: fromPage,
        toPage: toPage,
        targetPages: targetPages,
        nextStartPage: nextStartPage,
        bonusPages: bonusPages,
        isExtraReading: isExtraReading,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pagesRead = (toPage - fromPage + 1).clamp(1, totalQuranPages);
    final completedPages = toPage.clamp(0, totalQuranPages);
    final remainingPages = (totalQuranPages - completedPages).clamp(0, totalQuranPages);
    final progressPercent = (completedPages / totalQuranPages).clamp(0.0, 1.0);
    final daysToFinish = targetPages > 0 ? (remainingPages / targetPages).ceil() : 0;

    return AlertDialog(
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Celebration Icon with Glow
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD4AF37), Color(0xFFF3C74C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 12),

            // Title
            Text(
              isExtraReading
                  ? context.tr('celeb_extra_title')
                  : context.tr('celeb_done_title'),
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 17.5,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),

            // Quranic Ayah
            Text(
              isExtraReading
                  ? '﴿ وَزِدْنَاهُمْ هُدًى ﴾'
                  : '﴿ إِنَّ هَٰذَا الْقُرْآنَ يَهْدِي لِلَّتِي هِيَ أَقْوَمُ ﴾',
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 14),

            // Summary Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : const Color(0xFFF4EDE2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        isExtraReading ? context.tr('celeb_read_extra') : context.tr('celeb_read'),
                        style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          '${context.tr('celeb_page_short')} $fromPage - $toPage ($pagesRead ${context.tr('celeb_page_word')})',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (bonusPages > 0) ...[
                    const Divider(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.stars_rounded, color: Color(0xFFD4AF37), size: 16),
                        const SizedBox(width: 4),
                        Text(
                          context.tr('celeb_bonus_label'),
                          style: GoogleFonts.rubik(fontSize: 12, color: const Color(0xFFD4AF37)),
                        ),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            '+$bonusPages ${context.tr('celeb_bonus_pages')}',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFD4AF37),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const Divider(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('celeb_next_starts'),
                          style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${context.tr('celeb_page_word')} $nextStartPage',
                          style: GoogleFonts.rubik(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Quran Completion Progress Bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        context.tr('celeb_khatmah_path'),
                        style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${(progressPercent * 100).toStringAsFixed(1)}%',
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progressPercent,
                    minHeight: 7,
                    backgroundColor: Colors.grey.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${context.tr('celeb_remaining_prefix')} $remainingPages ${context.tr('celeb_remaining_mid')} $daysToFinish ${context.tr('celeb_days_word')}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Action Button
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  context.tr('celeb_save_btn'),
                  style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
