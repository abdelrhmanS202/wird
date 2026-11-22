import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

class IslamicAyahMarker extends StatelessWidget {
  final int number;
  final bool isDark;
  final bool isSelected;
  final VoidCallback? onTap;

  const IslamicAyahMarker({
    super.key,
    required this.number,
    this.isDark = false,
    this.isSelected = false,
    this.onTap,
  });

  /// Convert Western digits (1, 2, 3...) to authentic Arabic-Indic digits (١, ٢, ٣...)
  static String toArabicDigits(int num) {
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    final str = num.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final code = str.codeUnitAt(i) - 48; // '0' is 48
      if (code >= 0 && code <= 9) {
        buffer.write(arabicDigits[code]);
      } else {
        buffer.write(str[i]);
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final arabicNumber = toArabicDigits(number);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accent.withValues(alpha: 0.35)
              : (isDark ? const Color(0xFF1E382B) : const Color(0xFFEFF7EE)),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.accent.withValues(alpha: 0.3)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Islamic Rosette Symbol
            CustomPaint(
              size: const Size(22, 22),
              painter: _IslamicRosettePainter(
                fillColor: isSelected
                    ? AppColors.accent
                    : (isDark ? const Color(0xFF2C5640) : const Color(0xFFC7E2C2)),
                borderColor: AppColors.accent,
              ),
              child: SizedBox(
                width: 22,
                height: 22,
                child: Center(
                  child: Text(
                    arabicNumber,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: arabicNumber.length > 2 ? 10 : 11.5,
                      fontWeight: FontWeight.bold,
                      height: 1.1,
                      color: isDark ? AppColors.white : AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IslamicRosettePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  _IslamicRosettePainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintFill = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;

    final paintStroke = Paint()
      ..color = borderColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2.1;

    // Draw circular base with soft Islamic ring
    canvas.drawCircle(center, radius, paintFill);
    canvas.drawCircle(center, radius, paintStroke);

    // Decorative inner dots/rosette accents
    final accentPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(center.dx, center.dy - radius + 1.5), 1.2, accentPaint);
    canvas.drawCircle(Offset(center.dx, center.dy + radius - 1.5), 1.2, accentPaint);
    canvas.drawCircle(Offset(center.dx - radius + 1.5, center.dy), 1.2, accentPaint);
    canvas.drawCircle(Offset(center.dx + radius - 1.5, center.dy), 1.2, accentPaint);
  }

  @override
  bool shouldRepaint(covariant _IslamicRosettePainter oldDelegate) {
    return oldDelegate.fillColor != fillColor || oldDelegate.borderColor != borderColor;
  }
}
