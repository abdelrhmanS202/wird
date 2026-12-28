import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/ui_utils.dart';
import '../../data/models/quran_models.dart';
import '../services/quran_audio_service.dart';
import 'quran_live_voice_range_sheet.dart';
import 'quran_playback_range_sheet.dart';

/// Floating Control Dock (الزر الطاير فوق المصحف: التسميع، الاستماع، العدسة، والتمرير التلقائي)
class MushafFloatingBar extends StatefulWidget {
  final bool isDark;
  final SurahInfo currentSurah;
  final int currentPage;
  final bool isMushafMicActive;
  final bool isTarteelBlurMode;
  final bool isAutoScrolling;
  final bool isAutoScrollPaused;
  final double autoScrollSpeed;
  final VoidCallback onToggleMic;
  final void Function(int surahNumber, int fromAyah, int toAyah) onStartTargetedVoice;
  final VoidCallback onToggleBlur;
  final VoidCallback onToggleAutoScroll;
  final VoidCallback onToggleAutoScrollPause;
  final ValueChanged<double> onAutoScrollSpeedChanged;
  final VoidCallback onStopAutoScroll;

  const MushafFloatingBar({
    super.key,
    required this.isDark,
    required this.currentSurah,
    required this.currentPage,
    required this.isMushafMicActive,
    required this.isTarteelBlurMode,
    this.isAutoScrolling = false,
    this.isAutoScrollPaused = false,
    this.autoScrollSpeed = 1.0,
    required this.onToggleMic,
    required this.onStartTargetedVoice,
    required this.onToggleBlur,
    required this.onToggleAutoScroll,
    required this.onToggleAutoScrollPause,
    required this.onAutoScrollSpeedChanged,
    required this.onStopAutoScroll,
  });

  @override
  State<MushafFloatingBar> createState() => _MushafFloatingBarState();
}

class _MushafFloatingBarState extends State<MushafFloatingBar> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.instance;
    final isAudioActive = audio.hasActiveAudio && audio.isPlaying;
    final hasAudio = audio.hasActiveAudio;

    final bool anyModeActive =
        isAudioActive || hasAudio || widget.isMushafMicActive || widget.isTarteelBlurMode || widget.isAutoScrolling;
    final bool hasSecondaryRow = hasAudio || widget.isAutoScrolling;
    final IconData collapsedIcon = (isAudioActive || hasAudio)
        ? Icons.graphic_eq_rounded
        : (widget.isAutoScrolling
            ? Icons.swap_vert_circle_rounded
            : (widget.isMushafMicActive
                ? Icons.mic_rounded
                : (widget.isTarteelBlurMode
                    ? Icons.search_rounded
                    : Icons.play_arrow_rounded)));

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: AlignmentDirectional.centerStart,
        child: !_isExpanded
            ? Material(
                elevation: 10,
                shadowColor: Colors.black.withValues(alpha: 0.3),
                shape: const CircleBorder(),
                color: anyModeActive
                    ? AppColors.primary
                    : (widget.isDark ? const Color(0xFF142B1F) : Colors.white),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _isExpanded = true),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: anyModeActive
                            ? Colors.white.withValues(alpha: 0.25)
                            : AppColors.primary.withValues(alpha: 0.3),
                        width: 1.4,
                      ),
                    ),
                    child: Icon(
                      collapsedIcon,
                      size: collapsedIcon == Icons.play_arrow_rounded ? 28 : 24,
                      color: anyModeActive
                          ? Colors.white
                          : (widget.isDark ? Colors.white : AppColors.primary),
                    ),
                  ),
                ),
              )
            : Material(
                elevation: 10,
                shadowColor: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(hasSecondaryRow ? 24.r : 32.r),
                color: widget.isDark ? const Color(0xFF142B1F) : Colors.white,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: hasSecondaryRow ? 7.h : 5.h),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(hasSecondaryRow ? 24.r : 32.r),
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
                            // Collapse back to single button
                            InkWell(
                              onTap: () => setState(() => _isExpanded = false),
                              borderRadius: BorderRadius.circular(18.r),
                              child: Padding(
                                padding: EdgeInsets.all(5.w),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 17.sp,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                            UIUtils.hSpace4,

                            // 1. Mic Button (التسميع الصوتي المباشر على المصحف)
                            _buildFloatingActionBtn(
                              icon: Icons.mic_rounded,
                              label: widget.isMushafMicActive ? 'تسميع نشط' : 'تسميع',
                              color: widget.isMushafMicActive
                                  ? AppColors.primary
                                  : (widget.isDark ? Colors.white : AppColors.primary),
                              isActive: widget.isMushafMicActive,
                              onTap: widget.onToggleMic,
                              onLongPress: () => QuranLiveVoiceRangeSheet.show(
                                context,
                                pageNumber: widget.currentPage,
                                initialSurah: widget.currentSurah,
                                onStartOnMushaf: widget.onStartTargetedVoice,
                              ),
                              isDark: widget.isDark,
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
                                pageNumber: widget.currentPage,
                                initialSurah: widget.currentSurah,
                              ),
                              onLongPress: () => QuranPlaybackRangeSheet.show(
                                context,
                                pageNumber: widget.currentPage,
                                initialSurah: widget.currentSurah,
                              ),
                              isDark: widget.isDark,
                            ),

                            UIUtils.hSpace4,
                            Container(width: 1, height: 22.h, color: Colors.grey.withValues(alpha: 0.25)),
                            UIUtils.hSpace4,

                            // 3. Tarteel Lens / Blur Mode (أيقونة العدسة / إخفاء وإظهار بضباب)
                            InkWell(
                              onTap: widget.onToggleBlur,
                              borderRadius: BorderRadius.circular(20.r),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: widget.isTarteelBlurMode
                                      ? AppColors.primary
                                      : AppColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      widget.isTarteelBlurMode ? Icons.visibility_off_rounded : Icons.search_rounded,
                                      size: 17.sp,
                                      color: widget.isTarteelBlurMode ? Colors.white : AppColors.primary,
                                    ),
                                    UIUtils.hSpace4,
                                    Text(
                                      widget.isTarteelBlurMode ? 'ضباب' : 'العدسة',
                                      style: GoogleFonts.rubik(
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.bold,
                                        color: widget.isTarteelBlurMode ? Colors.white : AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            UIUtils.hSpace4,
                            Container(width: 1, height: 22.h, color: Colors.grey.withValues(alpha: 0.25)),
                            UIUtils.hSpace4,

                            // 4. Auto Scroll Button (التمرير التلقائي الهادئ بجانب العدسة)
                            InkWell(
                              onTap: widget.onToggleAutoScroll,
                              borderRadius: BorderRadius.circular(20.r),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                                decoration: BoxDecoration(
                                  color: widget.isAutoScrolling
                                      ? AppColors.primary
                                      : AppColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      widget.isAutoScrolling
                                          ? (widget.isAutoScrollPaused
                                              ? Icons.pause_circle_outline_rounded
                                              : Icons.keyboard_double_arrow_down_rounded)
                                          : Icons.unfold_more_double_rounded,
                                      size: 17.sp,
                                      color: widget.isAutoScrolling ? Colors.white : AppColors.primary,
                                    ),
                                    UIUtils.hSpace4,
                                    Text(
                                      'تمرير',
                                      style: GoogleFonts.rubik(
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.bold,
                                        color: widget.isAutoScrolling ? Colors.white : AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              if (widget.isAutoScrolling) ...[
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
                      // Play / Pause Auto Scroll
                      InkWell(
                        onTap: widget.onToggleAutoScrollPause,
                        borderRadius: BorderRadius.circular(20.r),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 2.h),
                          child: Icon(
                            widget.isAutoScrollPaused
                                ? Icons.play_circle_fill_rounded
                                : Icons.pause_circle_filled_rounded,
                            color: AppColors.primary,
                            size: 26.sp,
                          ),
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        'السرعة:',
                        style: GoogleFonts.rubik(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      for (final speed in const [0.5, 1.0, 1.5, 2.0]) ...[
                        _buildSpeedChip(
                          speed: speed,
                          isSelected: (widget.autoScrollSpeed - speed).abs() < 0.01,
                          isDark: widget.isDark,
                          onTap: () => widget.onAutoScrollSpeedChanged(speed),
                        ),
                        SizedBox(width: 4.w),
                      ],
                      SizedBox(width: 2.w),
                      // Stop Auto Scroll
                      InkWell(
                        onTap: widget.onStopAutoScroll,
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
                      // Previous Ayah
                      InkWell(
                        onTap: audio.hasPreviousAyah ? () => audio.skipPrevious() : null,
                        borderRadius: BorderRadius.circular(18.r),
                        child: Padding(
                          padding: EdgeInsets.all(3.w),
                          child: Icon(
                            Icons.skip_previous_rounded,
                            size: 21.sp,
                            color: audio.hasPreviousAyah
                                ? (widget.isDark ? Colors.white : AppColors.primary)
                                : Colors.grey.withValues(alpha: 0.4),
                          ),
                        ),
                      ),

                      // Play / Pause
                      InkWell(
                        onTap: () => audio.togglePlayPause(),
                        borderRadius: BorderRadius.circular(20.r),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 2.h),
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

                      // Next Ayah
                      InkWell(
                        onTap: audio.hasNextAyah ? () => audio.skipNext() : null,
                        borderRadius: BorderRadius.circular(18.r),
                        child: Padding(
                          padding: EdgeInsets.all(3.w),
                          child: Icon(
                            Icons.skip_next_rounded,
                            size: 21.sp,
                            color: audio.hasNextAyah
                                ? (widget.isDark ? Colors.white : AppColors.primary)
                                : Colors.grey.withValues(alpha: 0.4),
                          ),
                        ),
                      ),

                      SizedBox(width: 4.w),

                      // Speed chips: 0.75x, 1x, 1.25x, 1.5x
                      for (final speed in const [0.75, 1.0, 1.25, 1.5]) ...[
                        _buildSpeedChip(
                          speed: speed,
                          isSelected: (audio.playbackSpeed - speed).abs() < 0.01,
                          isDark: widget.isDark,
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
