import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/khatmah_entity.dart';

class RecordProgressSheet extends StatefulWidget {
  final KhatmahEntity khatmah;
  final Function(int fromPage, int toPage) onConfirm;

  const RecordProgressSheet({
    super.key,
    required this.khatmah,
    required this.onConfirm,
  });

  static void show(
    BuildContext context, {
    required KhatmahEntity khatmah,
    required Function(int fromPage, int toPage) onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RecordProgressSheet(
        khatmah: khatmah,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<RecordProgressSheet> createState() => _RecordProgressSheetState();
}

class _RecordProgressSheetState extends State<RecordProgressSheet> {
  late int fromPage;
  late int toPage;

  @override
  void initState() {
    super.initState();
    fromPage = widget.khatmah.todayStartPage;
    toPage = widget.khatmah.todayEndPage;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalRead = (toPage - fromPage + 1).clamp(0, 604);
    final target = widget.khatmah.dailyTargetPages;
    final bonus = totalRead > target ? totalRead - target : 0;
    final surfaceBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final boxBg = isDark ? const Color(0xFF162B21) : const Color(0xFFF3EBE0);

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 25,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 18),
          Text(
            'تسجيل قراءة الورد',
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
            ),
          ),
          const SizedBox(height: 22),

          // Stepper / Inputs (NO OUTLINES)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildPageSelector(
                label: 'من صفحة',
                value: fromPage,
                boxBg: boxBg,
                isDark: isDark,
                onDecrement: () {
                  if (fromPage > 1) setState(() => fromPage--);
                },
                onIncrement: () {
                  if (fromPage < toPage) setState(() => fromPage++);
                },
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_rounded, color: AppColors.accent, size: 22),
              ),
              _buildPageSelector(
                label: 'إلى صفحة',
                value: toPage,
                boxBg: boxBg,
                isDark: isDark,
                onDecrement: () {
                  if (toPage > fromPage) setState(() => toPage--);
                },
                onIncrement: () {
                  if (toPage < 604) setState(() => toPage++);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Bonus indicator banner (Soft fill, NO OUTLINE)
          if (bonus > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.goldBonus.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: AppColors.goldBonus, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'ما شاء الله! ستكسب $bonus صفحة إضافية كبونص تشجيعي!',
                      style: GoogleFonts.rubik(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),

          // Confirm Button
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                widget.onConfirm(fromPage, toPage);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                'تأكيد قراءة $totalRead صفحة',
                style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageSelector({
    required String label,
    required int value,
    required Color boxBg,
    required bool isDark,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.rubik(fontSize: 12, color: AppColors.textSecondaryLight),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: boxBg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_rounded, size: 20),
                onPressed: onDecrement,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '$value',
                  style: GoogleFonts.rubik(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.accent : AppColors.primary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_rounded, size: 20),
                onPressed: onIncrement,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
