import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/hadith_item_model.dart';
import '../controllers/hadith_audio_controller.dart';

String _formatDuration(Duration d) {
  final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// A quiet, calm, modern inline audio player for Hadith recitation
class HadithInlineAudioPlayer extends StatelessWidget {
  final HadithItemModel hadith;
  final HadithAudioController controller;

  const HadithInlineAudioPlayer({
    super.key,
    required this.hadith,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isActive = controller.isHadithActive(hadith.id);
    final isPlaying = controller.isHadithPlaying(hadith.id);
    final isLoading = controller.isLoading && controller.currentHadithId == hadith.id;
    final audioUrl = HadithAudioController.getAudioUrl(hadith);

    // If audio is not yet mapped for this book
    if (audioUrl == null) {
      return const SizedBox.shrink();
    }

    // Active playing state: Clean, minimal, single-block layout
    if (isActive) {
      final pos = controller.position;
      final dur = controller.duration;
      final maxSec = dur.inSeconds > 0 ? dur.inSeconds.toDouble() : 1.0;
      final curSec = pos.inSeconds.toDouble().clamp(0.0, maxSec);

      return Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF14241B) : const Color(0xFFF3F7F4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFDCE8E0),
            width: 0.8,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Controls row
            Row(
              children: [
                // Play / Pause button
                InkWell(
                  onTap: () => controller.togglePlayPause(hadith),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: isLoading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: AppColors.primary,
                              ),
                            )
                          : Icon(
                              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              size: 18,
                              color: AppColors.primary,
                            ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Title & Duration
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'استماع للحديث',
                        style: GoogleFonts.rubik(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : AppColors.primary,
                        ),
                      ),
                      Text(
                        '${_formatDuration(pos)} / ${_formatDuration(dur)}',
                        style: GoogleFonts.rubik(
                          fontSize: 10,
                          color: isDark ? Colors.white54 : Colors.black45,
                        ),
                      ),
                    ],
                  ),
                ),

                // Speed selector
                InkWell(
                  onTap: () {
                    final speeds = [1.0, 1.25, 1.5];
                    final nextIdx = (speeds.indexOf(controller.speed) + 1) % speeds.length;
                    controller.setSpeed(speeds[nextIdx]);
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${controller.speed}x',
                      style: GoogleFonts.rubik(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 6),

                // Stop button
                InkWell(
                  onTap: controller.stop,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: isDark ? Colors.white38 : Colors.black38,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 2),

            // Minimal slim slider
            SliderTheme(
              data: SliderThemeData(
                trackHeight: 2.2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4.5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                activeTrackColor: AppColors.primary,
                inactiveTrackColor: isDark ? Colors.white12 : const Color(0xFFD5DFD8),
                thumbColor: AppColors.primary,
              ),
              child: Slider(
                value: curSec,
                min: 0.0,
                max: maxSec,
                onChanged: (val) {
                  controller.seek(Duration(seconds: val.toInt()));
                },
              ),
            ),
          ],
        ),
      );
    }

    // Default Inactive State: Calm, quiet, minimal pill
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => controller.playHadith(hadith),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF6F8F6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? Colors.white10 : const Color(0xFFE2EBE5),
                width: 0.7,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.play_circle_outline_rounded,
                  size: 18,
                  color: isDark ? AppColors.goldBonus : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'استماع لقراءة الحديث الشريف 🎧',
                    style: GoogleFonts.rubik(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white70 : AppColors.textPrimaryLight,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  'تشغيل',
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.goldBonus : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating mini player shown at the bottom of the screen when audio is active
class HadithMiniFloatingPlayer extends StatelessWidget {
  final HadithAudioController controller;
  final VoidCallback onJumpToPlayingHadith;

  const HadithMiniFloatingPlayer({
    super.key,
    required this.controller,
    required this.onJumpToPlayingHadith,
  });

  @override
  Widget build(BuildContext context) {
    if (!controller.hasActiveAudio) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPlaying = controller.isPlaying;
    final hadithNum = controller.currentHadithNumber ?? 1;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14241B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE0E8E3),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onJumpToPlayingHadith,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq_rounded, color: AppColors.primary, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'جاري الاستماع: الحديث #$hadithNum',
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.primary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
              color: AppColors.primary,
              size: 24,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () {
              if (isPlaying) {
                controller.pause();
              } else {
                controller.resume();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 16, color: Colors.grey),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            onPressed: controller.stop,
          ),
        ],
      ),
    );
  }
}
