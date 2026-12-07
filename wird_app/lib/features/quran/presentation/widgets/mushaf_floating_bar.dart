import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_audio_service.dart';
import 'quran_live_voice_range_sheet.dart';
import 'quran_playback_range_sheet.dart';

/// Floating Control Dock (الزر الطاير فوق المصحف: تشغيل القرآن، المايك، العدسة)
class MushafFloatingBar extends StatelessWidget {
  final bool isDark;
  final SurahInfo currentSurah;
  final int currentPage;
  final bool isMushafMicActive;
  final bool isTarteelBlurMode;
  final VoidCallback onToggleMic;
  final void Function(int surahNumber, int fromAyah, int toAyah) onStartTargetedVoice;
  final VoidCallback onToggleBlur;

  const MushafFloatingBar({
    super.key,
    required this.isDark,
    required this.currentSurah,
    required this.currentPage,
    required this.isMushafMicActive,
    required this.isTarteelBlurMode,
    required this.onToggleMic,
    required this.onStartTargetedVoice,
    required this.onToggleBlur,
  });

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.instance;
    final isAudioActive = audio.hasActiveAudio && audio.isPlaying;
    final hasAudio = audio.hasActiveAudio;

    return Center(
      child: Material(
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(hasAudio ? 24.r : 32.r),
        color: isDark ? const Color(0xFF142B1F) : Colors.white,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: hasAudio ? 7.h : 5.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(hasAudio ? 24.r : 32.r),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 1. Mic Button (التسميع الصوتي المباشر على المصحف)
                    _buildFloatingActionBtn(
                      icon: Icons.mic_rounded,
                      label: isMushafMicActive ? 'تسميع نشط' : 'تسميع',
                      color: isMushafMicActive
                          ? AppColors.accent
                          : (isDark ? Colors.white : AppColors.primary),
                      isActive: isMushafMicActive,
                      onTap: onToggleMic,
                      onLongPress: () => QuranLiveVoiceRangeSheet.show(
                        context,
                        pageNumber: currentPage,
                        initialSurah: currentSurah,
                        onStartOnMushaf: onStartTargetedVoice,
                      ),
                      isDark: isDark,
                    ),

                    UIUtils.hSpace4,
                    Container(width: 1, height: 22.h, color: Colors.grey.withValues(alpha: 0.25)),
                    UIUtils.hSpace4,

                    // 2. Audio Playback Button (تشغيل / نطاق التلاوة)
                    _buildFloatingActionBtn(
                      icon: isAudioActive ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
                      label: isAudioActive ? 'جارٍ الاستماع' : 'استماع',
                      color: AppColors.primary,
                      isActive: hasAudio,
                      onTap: () => QuranPlaybackRangeSheet.show(
                        context,
                        pageNumber: currentPage,
                        initialSurah: currentSurah,
                      ),
                      onLongPress: () => QuranPlaybackRangeSheet.show(
                        context,
                        pageNumber: currentPage,
                        initialSurah: currentSurah,
                      ),
                      isDark: isDark,
                    ),

                    UIUtils.hSpace4,
                    Container(width: 1, height: 22.h, color: Colors.grey.withValues(alpha: 0.25)),
                    UIUtils.hSpace4,

                    // 3. Tarteel Lens / Blur Mode (أيقونة العدسة / إخفاء وإظهار بضباب)
                    InkWell(
                      onTap: onToggleBlur,
                      borderRadius: BorderRadius.circular(20.r),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: isTarteelBlurMode
                              ? AppColors.primary
                              : AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isTarteelBlurMode ? Icons.visibility_off_rounded : Icons.search_rounded,
                              size: 17.sp,
                              color: isTarteelBlurMode ? Colors.white : AppColors.primary,
                            ),
                            UIUtils.hSpace4,
                            Text(
                              isTarteelBlurMode ? 'ضباب' : 'العدسة',
                              style: GoogleFonts.rubik(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                                color: isTarteelBlurMode ? Colors.white : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasAudio) ...[
                SizedBox(height: 6.h),
                Container(
                  height: 1,
                  width: 220.w,
                  color: Colors.grey.withValues(alpha: 0.18),
                ),
                SizedBox(height: 6.h),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Play / Pause
                      InkWell(
                        onTap: () => audio.togglePlayPause(),
                        borderRadius: BorderRadius.circular(20.r),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
                          child: audio.isLoading
                              ? SizedBox(
                                  width: 22.sp,
                                  height: 22.sp,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation(AppColors.primary),
                                  ),
                                )
                              : Icon(
                                  audio.isPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_fill_rounded,
                                  color: AppColors.primary,
                                  size: 26.sp,
                                ),
                        ),
                      ),

                      SizedBox(width: 6.w),

                      // Speed chips: 0.75x, 1x, 1.25x, 1.5x
                      for (final speed in const [0.75, 1.0, 1.25, 1.5]) ...[
                        _buildSpeedChip(
                          speed: speed,
                          isSelected: (audio.playbackSpeed - speed).abs() < 0.01,
                          isDark: isDark,
                          onTap: () => audio.setPlaybackSpeed(speed),
                        ),
                        SizedBox(width: 4.w),
                      ],

                      SizedBox(width: 2.w),

                      // Stop / Close
                      InkWell(
                        onTap: () => audio.stop(),
                        borderRadius: BorderRadius.circular(20.r),
                        child: Container(
                          padding: EdgeInsets.all(5.r),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.stop_rounded,
                            size: 16.sp,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedChip({
    required double speed,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final label = speed == 1.0 ? '1x' : '${speed}x';
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary
              : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.primary.withValues(alpha: 0.08)),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 10.5.sp,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? Colors.white
                : (isDark ? AppColors.textPrimaryDark : AppColors.primary),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required VoidCallback onLongPress,
    required bool isDark,
    bool isActive = false,
  }) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 17.sp,
              color: color,
            ),
            UIUtils.hSpace4,
            Text(
              label,
              style: GoogleFonts.rubik(
                fontSize: 11.sp,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
