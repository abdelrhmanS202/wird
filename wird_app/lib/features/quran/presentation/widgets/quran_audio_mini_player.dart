import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/datasources/quran_data_source.dart';
import '../services/quran_audio_service.dart';
import 'ayah_detail_sheet.dart';

/// Live Recitation Mini-Player Floating Bar (Syncs with audio playback)
class QuranAudioMiniPlayer extends StatelessWidget {
  final int currentPage;
  final bool isTajweed;
  final bool isDark;

  const QuranAudioMiniPlayer({
    super.key,
    required this.currentPage,
    required this.isTajweed,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.instance;
    if (!audio.hasActiveAudio) return const SizedBox.shrink();

    final isPlaying = audio.isPlaying;
    final isLoading = audio.isLoading;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF193325) : const Color(0xFFEFF7EE),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          final ayahs = QuranDataSource.getAyahsForPage(currentPage);
          final currentAyahItem = ayahs.firstWhere(
            (a) => a.numberInSurah == audio.currentAyahNumber,
            orElse: () => ayahs.first,
          );
          AyahDetailSheet.show(context, currentAyahItem, isTajweedEnabled: isTajweed);
        },
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            // Sound Indicator
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlaying ? Icons.graphic_eq_rounded : Icons.audiotrack_rounded,
                color: AppColors.accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),

            // Reciter & Ayah Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          audio.selectedReciter.name,
                          style: GoogleFonts.rubik(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (audio.repeatCountPerAyah > 1) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'تكرار ${audio.currentAyahRepeatCounter}/${audio.repeatCountPerAyah}',
                            style: GoogleFonts.rubik(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'آية (${audio.currentAyahNumber}) من سورة ${audio.currentSurahName} • نطاق (${audio.fromAyah}-${audio.toAyah})',
                    style: GoogleFonts.rubik(
                      fontSize: 11,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),

            // Play / Pause Button
            IconButton(
              icon: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    )
                  : Icon(
                      isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                      color: AppColors.primary,
                      size: 32,
                    ),
              onPressed: () => audio.togglePlayPause(),
            ),

            // Stop Button
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.error),
              tooltip: 'إيقاف التلاوة',
              onPressed: () => audio.stop(),
            ),
          ],
        ),
      ),
    );
  }
}
