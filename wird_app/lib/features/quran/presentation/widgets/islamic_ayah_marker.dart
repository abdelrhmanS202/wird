import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

class IslamicAyahMarker extends StatelessWidget {
  final int number;
  final bool isDark;
  final bool isSelected;
  final bool isMutashabih;
  final VoidCallback? onTap;

  const IslamicAyahMarker({
    super.key,
    required this.number,
    this.isDark = false,
    this.isSelected = false,
    this.isMutashabih = false,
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
    final isThreeDigits = arabicNumber.length >= 3;
    final double width = isThreeDigits ? 32 : 28;
    const double height = 28;

    const goldDark = Color(0xFFFFD54F);
    const goldLight = Color(0xFFB8860B);
    final goldColor = isDark ? goldDark : goldLight;

    final inkColor = isSelected
        ? AppColors.accent
        : (isMutashabih
            ? goldColor
            : (isDark ? const Color(0xFFEAE3D2) : Colors.black));

    final highlightFill = isSelected
        ? AppColors.accent.withValues(alpha: 0.18)
        : (isMutashabih
            ? const Color(0xFFD4AF37).withValues(alpha: isDark ? 0.24 : 0.20)
            : Colors.transparent);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: SizedBox(
          width: width,
          height: height,
          child: CustomPaint(
            painter: _MushafAyahRosettePainter(
              inkColor: inkColor,
              highlightFill: highlightFill,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    arabicNumber,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: GoogleFonts.amiri(
                      fontSize: isThreeDigits ? 11 : 12.5,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                      color: inkColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Authentic Medina Mushaf 8-pointed rosette (۝) with inner ring and finials.
class _MushafAyahRosettePainter extends CustomPainter {
  final Color inkColor;
  final Color highlightFill;

  _MushafAyahRosettePainter({
    required this.inkColor,
    required this.highlightFill,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rx = (size.width / 2) - 1.5;
    final ry = (size.height / 2) - 1.5;

    final strokePaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeJoin = StrokeJoin.round;

    final thinStrokePaint = Paint()
      ..color = inkColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    final fillPaint = Paint()
      ..color = highlightFill
      ..style = PaintingStyle.fill;

    // 8-lobed Mushaf rosette outer contour
    final outerPath = Path();
    const lobes = 8;
    const steps = 64;
    for (int i = 0; i <= steps; i++) {
      final theta = (i / steps) * 2 * math.pi;
      final wave = 0.88 + 0.12 * math.cos(lobes * theta);
      final x = center.dx + rx * wave * math.cos(theta);
      final y = center.dy + ry * wave * math.sin(theta);
      if (i == 0) {
        outerPath.moveTo(x, y);
      } else {
        outerPath.lineTo(x, y);
      }
    }
    outerPath.close();

    if (highlightFill.a > 0) {
      canvas.drawPath(outerPath, fillPaint);
    }
    canvas.drawPath(outerPath, strokePaint);

    // Inner oval/circle frame for the verse number
    final innerRect = Rect.fromCenter(
      center: center,
      width: (rx * 2) * 0.72,
      height: (ry * 2) * 0.72,
    );
    canvas.drawOval(innerRect, thinStrokePaint);

    // Subtle top & bottom Mushaf finial dots
    final dotPaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(center.dx, center.dy - ry + 0.4), 1.0, dotPaint);
    canvas.drawCircle(Offset(center.dx, center.dy + ry - 0.4), 1.0, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _MushafAyahRosettePainter oldDelegate) {
    return oldDelegate.inkColor != inkColor ||
        oldDelegate.highlightFill != highlightFill;
  }
}
