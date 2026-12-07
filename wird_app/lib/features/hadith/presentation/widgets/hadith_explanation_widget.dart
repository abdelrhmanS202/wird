import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

/// A modern, structured, and calm explanation widget for Hadith commentary
class ModernHadithExplanationView extends StatelessWidget {
  final String explanation;
  final double fontScale;

  const ModernHadithExplanationView({
    super.key,
    required this.explanation,
    required this.fontScale,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // If not structured with sections, display a clean calm container
    if (!explanation.contains('【')) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF102219) : const Color(0xFFFAF8F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white10 : const Color(0xFFE8E2D5),
            width: 0.7,
          ),
        ),
        child: Text(
          explanation,
          style: GoogleFonts.amiri(
            fontSize: 16.0 * fontScale,
            height: 1.95,
            color: isDark ? const Color(0xFFD6DFD9) : const Color(0xFF2C3530),
          ),
          textAlign: TextAlign.justify,
        ),
      );
    }

    // Split into structured sections: 【 غريب الألفاظ 】, 【 المعنى الإجمالي 】, 【 الفوائد والأحكام المستنبطة 】
    final sections = <Map<String, String>>[];
    final parts = explanation.split('【');
    for (final part in parts) {
      if (part.trim().isEmpty) continue;
      final closeIdx = part.indexOf('】');
      if (closeIdx != -1) {
        final title = part.substring(0, closeIdx).trim();
        final body = part.substring(closeIdx + 1).trim();
        sections.add({'title': title, 'body': body});
      } else {
        sections.add({'title': 'الشرح', 'body': part.trim()});
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: sections.map((sec) {
        final title = sec['title']!;
        final body = sec['body']!;

        Color badgeColor;
        IconData badgeIcon;
        if (title.contains('غريب') || title.contains('ألفاظ')) {
          badgeColor = const Color(0xFF2979FF);
          badgeIcon = Icons.translate_rounded;
        } else if (title.contains('معنى') || title.contains('إجمالي')) {
          badgeColor = AppColors.goldBonus;
          badgeIcon = Icons.lightbulb_outline_rounded;
        } else {
          badgeColor = AppColors.accent;
          badgeIcon = Icons.stars_rounded;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF102219) : const Color(0xFFFAF8F5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? Colors.white10 : const Color(0xFFE8E2D5),
              width: 0.7,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section Badge Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 13, color: badgeColor),
                    const SizedBox(width: 5),
                    Text(
                      title,
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Section Body Text
              Text(
                body,
                style: GoogleFonts.amiri(
                  fontSize: 16.0 * fontScale,
                  height: 1.95,
                  color: isDark ? const Color(0xFFD6DFD9) : const Color(0xFF2C3530),
                ),
                textAlign: TextAlign.justify,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
