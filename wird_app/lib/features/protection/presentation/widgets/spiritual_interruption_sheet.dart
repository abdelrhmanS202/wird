import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/protection_cubit.dart';

class SpiritualInterruptionSheet extends StatefulWidget {
  final String? blockedTarget;

  const SpiritualInterruptionSheet({super.key, this.blockedTarget});

  static Future<void> show(BuildContext context, {String? blockedTarget}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SpiritualInterruptionSheet(blockedTarget: blockedTarget),
    );
  }

  @override
  State<SpiritualInterruptionSheet> createState() => _SpiritualInterruptionSheetState();
}

class _SpiritualInterruptionSheetState extends State<SpiritualInterruptionSheet>
    with SingleTickerProviderStateMixin {
  final int _currentStep = 1; // 1: Istiatha, 2: Istighfar, 3: Completed
  final bool _isListening = false;
  final String _recognizedText = '';
  final String _statusMessage = 'اضغط على الميكروفون للتحقق الصوتي الحقيقي';
  final Color _statusColor = const Color(0xFFD0E5DC);

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    if (widget.blockedTarget != null && widget.blockedTarget!.trim().isNotEmpty) {
      di.sl<OfflineSyncService>().enqueueProtectionEvent(
        eventType: 'blocked_site',
        target: widget.blockedTarget!.trim(),
        category: 'research_site',
      );
    }
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _pulseController.reverse();
        } else if (status == AnimationStatus.dismissed) {
          _pulseController.forward();
        }
      });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _startMicListening() {
    Navigator.of(context).pop();
    context.read<ProtectionCubit>().triggerTestReminder();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.blockedTarget ?? 'لهذا المحتوى';

    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(color: Colors.black45, blurRadius: 24, offset: Offset(0, -6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Handle bar
          Container(
            width: 48,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 18),

          // Logo / Icon
          Container(
            width: 60,
            height: 60,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.goldBonus.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                AssetConstants.logo,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.shield_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Title
          Text(
            'لحظة من فضلك',
            style: GoogleFonts.rubik(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),

          // Ayah
          Text(
            _currentStep == 2
                ? '﴿ وَاسْتَغْفِرُوا اللَّهَ إِنَّ اللَّهَ غَفُورٌ رَّحِيمٌ ﴾'
                : '﴿ وَإِمَّا يَنزَغَنَّكَ مِنَ الشَّيْطَانِ نَزْغٌ فَاسْتَعِذْ بِاللَّهِ ﴾',
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              color: AppColors.goldBonus,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          // Mindful Message
          Text(
            'تذكّر وقوفك بين يدي الله.. أنت اخترت حجب وصولك $target ابتغاء مرضاته وحفظاً لقلبك',
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // Target Phrase Box (clean, soft, no harsh outline)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF144D37),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  _currentStep == 2 ? 'الخطوة الثانية: ذكر الله والاستغفار' : 'الخطوة الأولى: الاستعاذة بالله',
                  style: GoogleFonts.rubik(color: const Color(0xFFA3C2B3), fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  _currentStep == 2 ? 'أستغفر الله' : 'أعوذ بالله من الشيطان الرجيم',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rubik(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Mic Button Area
          GestureDetector(
            onTap: _isListening ? null : _startMicListening,
            child: AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final scale = 1.0 + (_pulseController.value * 0.18);
                return Transform.scale(
                  scale: _isListening ? scale : 1.0,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.goldBonus,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.goldBonus.withValues(alpha: _isListening ? 0.6 : 0.3),
                          blurRadius: _isListening ? 24 : 12,
                          spreadRadius: _isListening ? 6 : 2,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        _isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                        color: AppColors.primary,
                        size: 36,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Status message
          Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              color: _statusColor,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_recognizedText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'النص المقروء: "$_recognizedText"',
              style: GoogleFonts.rubik(color: Colors.white54, fontSize: 11.5),
            ),
          ],
          const SizedBox(height: 20),

          // Return to Safety Button
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white70, size: 18),
            label: Text(
              'الرجوع والابتعاد عن الشبهات',
              style: GoogleFonts.rubik(color: Colors.white70, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
