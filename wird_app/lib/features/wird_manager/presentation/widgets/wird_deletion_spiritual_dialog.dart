import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';

class WirdDeletionSpiritualDialog extends StatefulWidget {
  final WirdEntity wird;
  final VoidCallback onConfirmDelete;

  const WirdDeletionSpiritualDialog({
    super.key,
    required this.wird,
    required this.onConfirmDelete,
  });

  static Future<void> show(
    BuildContext context, {
    required WirdEntity wird,
    required VoidCallback onConfirmDelete,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => WirdDeletionSpiritualDialog(
        wird: wird,
        onConfirmDelete: onConfirmDelete,
      ),
    );
  }

  @override
  State<WirdDeletionSpiritualDialog> createState() => _WirdDeletionSpiritualDialogState();
}

class _WirdDeletionSpiritualDialogState extends State<WirdDeletionSpiritualDialog>
    with SingleTickerProviderStateMixin {
  static const int _totalReflectionSeconds = 30;
  int _remainingSeconds = _totalReflectionSeconds;
  Timer? _countdownTimer;
  AudioPlayer? _audioPlayer;
  StreamSubscription<void>? _playerCompleteSub;
  bool _isPlaying = false;
  bool _isDisposed = false;
  late AnimationController _pulseController;

  static const String _ayahAudioUrl = 'https://everyayah.com/data/Alafasy_128kbps/057016.mp3';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _startCountdown();
    _playSpiritualAyah();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _playSpiritualAyah() async {
    try {
      final player = AudioPlayer();
      _audioPlayer = player;
      _playerCompleteSub = player.onPlayerComplete.listen((_) {
        if (mounted && !_isDisposed) setState(() => _isPlaying = false);
      });
      await player.setSourceUrl(_ayahAudioUrl);
      if (_isDisposed || !mounted) {
        await player.dispose();
        return;
      }
      await player.resume();
      if (mounted && !_isDisposed) {
        setState(() => _isPlaying = true);
      }
    } catch (_) {
      // Offline fallback
      if (mounted && !_isDisposed) setState(() => _isPlaying = false);
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _countdownTimer?.cancel();
    _playerCompleteSub?.cancel();
    _pulseController.dispose();
    try {
      _audioPlayer?.stop();
      _audioPlayer?.dispose();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canDelete = _remainingSeconds == 0;

    return PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: isDark ? const Color(0xFF132219) : Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Warning Icon with Golden Glow
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8C3E14).withValues(alpha: 0.15 + (_pulseController.value * 0.1)),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.5 + (_pulseController.value * 0.5)),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFE65100),
                      size: 38,
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                context.tr('del_title'),
                style: GoogleFonts.rubik(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                '${context.tr('del_about_to')} (${widget.wird.title})',
                style: GoogleFonts.rubik(
                  fontSize: 13,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),

              // The Sacred Quranic Ayah Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF0F3123), const Color(0xFF082017)]
                        : [const Color(0xFFF1F8F4), const Color(0xFFE3F0E9)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '﴿ أَلَمْ يَأْنِ لِلَّذِينَ آمَنُوا أَن تَخْشَعَ قُلُوبُهُمْ لِذِكْرِ اللَّهِ وَمَا نَزَلَ مِنَ الْحَقِّ وَلَا يَكُونُوا كَالَّذِينَ أُوتُوا الْكِتَابَ مِن قَبْلُ فَطَالَ عَلَيْهِمُ الْأَمَدُ فَقَسَتْ قُلُوبُهُمْ ﴾',
                      style: GoogleFonts.amiri(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? const Color(0xFFFFD54F) : const Color(0xFF083B29),
                        height: 1.8,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isPlaying ? Icons.volume_up_rounded : Icons.volume_mute_rounded,
                          size: 16,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          context.tr('del_ayah_source'),
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 30 Seconds Mandatory Reflection Timer
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      value: canDelete ? 1.0 : (30 - _remainingSeconds) / 30,
                      strokeWidth: 2.5,
                      color: canDelete ? AppColors.success : const Color(0xFFE65100),
                      backgroundColor: Colors.grey.withValues(alpha: 0.2),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    canDelete
                        ? context.tr('del_timer_done')
                        : '${context.tr('del_timer_wait_prefix')}$_remainingSeconds ${context.tr('del_timer_wait_suffix')}',
                    style: GoogleFonts.rubik(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: canDelete ? AppColors.success : const Color(0xFFE65100),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // RETREAT & KEEP WIRD BUTTON (Primary Action)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            const Icon(Icons.favorite_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.tr('del_keep_snackbar'),
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: AppColors.primary,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 22),
                  label: Text(
                    context.tr('del_keep_btn'),
                    style: GoogleFonts.rubik(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 3,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // FINAL CONFIRM DELETE BUTTON (Locked for 30s)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: TextButton.icon(
                  onPressed: canDelete
                      ? () {
                          Navigator.pop(context);
                          widget.onConfirmDelete();
                        }
                      : null,
                  icon: Icon(
                    Icons.delete_forever_rounded,
                    size: 18,
                    color: canDelete ? AppColors.error : Colors.grey,
                  ),
                  label: Text(
                    canDelete
                        ? context.tr('del_confirm_btn')
                        : '${context.tr('del_locked_prefix')}$_remainingSeconds ${context.tr('del_locked_suffix')}',
                    style: GoogleFonts.rubik(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: canDelete ? AppColors.error : Colors.grey,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: canDelete
                        ? AppColors.error.withValues(alpha: 0.1)
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
