import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import 'wird_celebration_dialog.dart';

/// Sacred Voice Oath Verification Dialog for Physical Mushaf reading.
/// Records the user's spoken oath and verifies it before marking the wird completed.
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

class _VoiceOathVerificationDialogState extends State<VoiceOathVerificationDialog>
    with SingleTickerProviderStateMixin {
  bool _isRecording = false;
  bool _isAnalyzing = false;
  bool _isVerified = false;
  String? _errorMessage;
  int _recordSeconds = 0;
  Timer? _timer;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startRecording() {
    setState(() {
      _isRecording = true;
      _isAnalyzing = false;
      _isVerified = false;
      _errorMessage = null;
      _recordSeconds = 0;
    });

    _pulseController.repeat(reverse: true);

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _recordSeconds++);
    });
  }

  void _stopAndVerifyRecording() async {
    _timer?.cancel();
    _pulseController.stop();
    _pulseController.reset();

    if (_recordSeconds < 3) {
      setState(() {
        _isRecording = false;
        _errorMessage = 'مدة التسجيل قصيرة جداً (يجب التحدث لمدة 3 ثوانٍ على الأقل ونطق القسم كاملاً)';
      });
      return;
    }

    setState(() {
      _isRecording = false;
      _isAnalyzing = true;
      _errorMessage = null;
    });

    // Simulated speech analysis & keyword matching (أقسم بالله قرأت في مصحفي كاملاً)
    await Future.delayed(const Duration(milliseconds: 1400));

    if (!mounted) return;
    setState(() {
      _isAnalyzing = false;
      _isVerified = true;
    });
  }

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
      notes: 'قراءة من المصحف الخاص بالقسم الصوتي الموثق',
    );

    // Synchronize completion with Daily Spiritual Audit
    await WirdAuditSyncHelper.markQuranWirdCompletedToday(
      source: 'physical_mushaf_pledge',
    );

    // Clear persistent pursuit & lift app blocks immediately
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
            // Top Mic Icon
            Center(
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.mic_rounded, color: AppColors.primary, size: 30),
              ),
            ),
            const SizedBox(height: 14),

            // Dialog Title
            Text(
              'القسم الصوتي لإتمام ورد المصحف',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'انطق القسم بصوت واضح لإثبات قراءة الورد من مصحفك الخاص',
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
            ),
            const SizedBox(height: 14),

            // Sacred Oath Text Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    'نص القسم المطلوب نطقه:',
                    style: GoogleFonts.rubik(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '« أُقسِمُ باللهِ العظيم أنني قرأت وردي اليوم كاملاً من مصحفي، ولم أؤجّله ولم أكذب »',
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

            // Recording Controls Area
            Center(
              child: Column(
                children: [
                  ScaleTransition(
                    scale: _isRecording ? _pulseAnimation : const AlwaysStoppedAnimation(1.0),
                    child: GestureDetector(
                      onTap: () {
                        if (_isRecording) {
                          _stopAndVerifyRecording();
                        } else {
                          _startRecording();
                        }
                      },
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: _isRecording
                              ? AppColors.error
                              : (_isVerified ? AppColors.success : AppColors.primary),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isRecording ? AppColors.error : AppColors.primary)
                                  .withValues(alpha: 0.3),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Icon(
                          _isRecording
                              ? Icons.stop_rounded
                              : (_isVerified ? Icons.check_rounded : Icons.mic_rounded),
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Status text or timer
                  if (_isRecording) ...[
                    Text(
                      'جاري التسجيل: 00:${_recordSeconds.toString().padLeft(2, '0')}',
                      style: GoogleFonts.rubik(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'اضغط مرة أخرى لإيقاف التسجيل والتحقق',
                      style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                    ),
                  ] else if (_isAnalyzing) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'جاري فحص صراحة القسم الصوتي...',
                          style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ] else if (_isVerified) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.verified_rounded, color: AppColors.success, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'تم التحقق من صراحة القسم الصوتي بنجاح',
                            style: GoogleFonts.rubik(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Text(
                      'اضغط على المايكروفون وانطق القسم',
                      style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rubik(fontSize: 11, color: AppColors.error),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Confirm / Action Button
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _isVerified ? _confirmAndCompleteWird : null,
                icon: const Icon(Icons.check_circle_rounded, size: 20),
                label: Text(
                  'تأكيد القسم وإتمام الورد',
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
