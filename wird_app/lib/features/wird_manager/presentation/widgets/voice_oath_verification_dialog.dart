import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import 'wird_celebration_dialog.dart';

/// Solemn Pledge & Confirmation Dialog for Physical Mushaf reading.
/// Allows the user to solemnly acknowledge completing their daily wird from their physical Quran.
class VoiceOathVerificationDialog extends StatefulWidget {
  final WirdEntity wird;
  final int toPage;

  const VoiceOathVerificationDialog({
    super.key,
    required this.wird,
    required this.toPage,
  });

  static Future<void> show(
    BuildContext context, {
    required WirdEntity wird,
    required int toPage,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => VoiceOathVerificationDialog(wird: wird, toPage: toPage),
    );
  }

  @override
  State<VoiceOathVerificationDialog> createState() => _VoiceOathVerificationDialogState();
}

class _VoiceOathVerificationDialogState extends State<VoiceOathVerificationDialog> {
  bool _isPledged = false;

  void _confirmAndCompleteWird() async {
    final fromPage = widget.wird.currentPage;
    final toPage = widget.toPage.clamp(fromPage, 604);
    final pagesRead = toPage - fromPage + 1;
    final bonus = pagesRead > widget.wird.targetUnits ? pagesRead - widget.wird.targetUnits : 0;
    final nextStart = (toPage + 1).clamp(1, 604);

    final cubit = context.read<WirdCubit>();
    Navigator.pop(context); // Close dialog

    await cubit.logProgress(
      wirdId: widget.wird.id,
      fromPage: fromPage,
      toPage: toPage,
      readingMode: 'physical_mushaf',
      notes: 'إقرار وتأكيد إتمام الورد من المصحف الورقي',
    );

    // Synchronize completion with Daily Spiritual Audit
    await WirdAuditSyncHelper.markQuranWirdCompletedToday(
      source: 'physical_mushaf_pledge',
    );

    // Clear persistent pursuit reminders
    await WirdPursuitService.clearPursuit();

    // Show Celebration Dialog
    if (mounted) {
      WirdCelebrationDialog.show(
        context,
        title: widget.wird.title,
        fromPage: fromPage,
        toPage: toPage,
        targetPages: widget.wird.targetUnits,
        nextStartPage: nextStart,
        bonusPages: bonus,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Quran Icon
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.menu_book_rounded, color: AppColors.primary, size: 30),
              ),
            ),
            const SizedBox(height: 14),

            // Dialog Title
            Text(
              'أمانة إتمام الورد من المصحف الورقي',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'تقبل الله طاعتكم، تأكيد إتمام الورد أمانة ومسؤولية أمام الله تعالى',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
            ),
            const SizedBox(height: 14),

            // Sacred Oath / Pledge Text Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.2)),
              ),
              child: Column(
                children: [
                  Text(
                    'نص الإقرار والتعهد:',
                    style: GoogleFonts.rubik(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '« أُشْهِدُ اللهَ العظيم أنني أتممت قراءة وردي اليوم كاملاً من مصحفي الورقي بحفظ وأمانة وخشوع، دون تسويف أو ادعاء »',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      height: 1.6,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Checkbox for explicit confirmation
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isPledged ? AppColors.primary : Colors.grey.withValues(alpha: 0.25),
                ),
              ),
              child: CheckboxListTile(
                value: _isPledged,
                onChanged: (val) => setState(() => _isPledged = val ?? false),
                activeColor: AppColors.primary,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                title: Text(
                  'أشهد الله على صدق إقراري بإتمام هذا الورد',
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                  ),
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            const SizedBox(height: 20),

            // Confirm / Action Button
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isPledged ? _confirmAndCompleteWird : null,
                icon: const Icon(Icons.check_circle_rounded, size: 20),
                label: Text(
                  'تأكيد الإقرار وإتمام الورد',
                  style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.withValues(alpha: 0.3),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Cancel Button
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'الرجوع وتأكيد الورد لاحقاً',
                style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
