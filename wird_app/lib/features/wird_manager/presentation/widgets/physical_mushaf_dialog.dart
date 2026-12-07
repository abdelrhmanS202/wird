import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import 'voice_oath_verification_dialog.dart';

class PhysicalMushafDialog extends StatefulWidget {
  final WirdEntity wird;

  const PhysicalMushafDialog({super.key, required this.wird});

  static void show(BuildContext context, {required WirdEntity wird}) {
    showDialog(
      context: context,
      barrierDismissible: false, // Fixed dialog as requested!
      builder: (ctx) => PhysicalMushafDialog(wird: wird),
    );
  }

  @override
  State<PhysicalMushafDialog> createState() => _PhysicalMushafDialogState();
}

class _PhysicalMushafDialogState extends State<PhysicalMushafDialog> {
  late TextEditingController _toPageController;
  late int _fromPage;
  late int _targetEndPage;

  @override
  void initState() {
    super.initState();
    _fromPage = widget.wird.currentPage;
    _targetEndPage = widget.wird.todayEndPage;
    _toPageController = TextEditingController(text: _targetEndPage.toString());
  }

  @override
  void dispose() {
    _toPageController.dispose();
    super.dispose();
  }

  void _openVoiceOathDialog() {
    final toPage = int.tryParse(_toPageController.text.trim()) ?? _targetEndPage;
    final clampedToPage = toPage.clamp(_fromPage, 604);
    Navigator.pop(context); // Close physical mushaf dialog
    VoiceOathVerificationDialog.show(
      context,
      wird: widget.wird,
      toPage: clampedToPage,
    );
  }

  void _deferPledge() {
    context.read<WirdCubit>().setPendingPhysicalPledge(
          wirdId: widget.wird.id,
          pending: true,
        );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.tr('mushaf_defer_snack'),
          style: GoogleFonts.rubik(),
        ),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return AlertDialog(
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Sacred Quran Icon
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  color: AppColors.primary,
                  size: 42,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Dialog Title
            Text(
              context.tr('mushaf_dialog_title'),
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // Target Assignment Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.tr('mushaf_today_target'),
                        style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '${context.tr('mushaf_from_to_prefix')} $_fromPage ${context.tr('to_page_short')} $_targetEndPage',
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${context.tr('mushaf_target_qty')} ${widget.wird.targetUnits} ${context.tr('pages')}',
                    style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Editable Actual End Page
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('mushaf_reached_page'),
                    style: GoogleFonts.rubik(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 85,
                  child: TextField(
                    controller: _toPageController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.rubik(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                      fillColor: cardBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // SOLEMN OATH / PLEDGE CARD ("أشهد الله أني قرأت الورد ولم أؤجله")
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_user_rounded, color: AppColors.accent, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        context.tr('mushaf_pledge_header'),
                        style: GoogleFonts.rubik(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '« أُشهِدُ اللهَ العظيم أنني قرأت وردي اليوم كاملاً من مصحفي الخاص، ولم أؤجّله ولم أنسه. »',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(
                      fontSize: 16.5,
                      fontWeight: FontWeight.bold,
                      height: 1.6,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // CONFIRM BUTTON (Primary)
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _openVoiceOathDialog,
                icon: const Icon(Icons.mic_rounded, size: 20),
                label: Text(
                  context.tr('mushaf_pledge_btn'),
                  style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 8),

            // DEFER BUTTON (Secondary)
            TextButton.icon(
              onPressed: _deferPledge,
              icon: const Icon(Icons.access_time_rounded, size: 16, color: Colors.grey),
              label: Text(
                context.tr('mushaf_defer_btn'),
                style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
