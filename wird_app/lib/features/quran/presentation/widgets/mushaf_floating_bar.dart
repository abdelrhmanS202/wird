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

    return Center(
      child: Material(
        elevation: 10,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(32.r),
        color: isDark ? const Color(0xFF142B1F) : Colors.white,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32.r),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: FittedBox(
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

                // 2. Audio Playback Button (تشغيل تلاوة القرآن)
                _buildFloatingActionBtn(
                  icon: isAudioActive ? Icons.graphic_eq_rounded : Icons.headphones_rounded,
                  label: isAudioActive ? 'جارٍ الاستماع' : 'استماع',
                  color: AppColors.primary,
                  isActive: isAudioActive,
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
