import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/reciter_model.dart';
import '../controllers/adhkar_audio_controller.dart';

class AdhkarAudioPlayerSheet extends StatefulWidget {
  final String category; // 'sabah' or 'masaa'
  final String categoryDisplayName;

  const AdhkarAudioPlayerSheet({
    super.key,
    required this.category,
    required this.categoryDisplayName,
  });

  static void show(
    BuildContext context, {
    required String category,
    required String categoryDisplayName,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AdhkarAudioPlayerSheet(
        category: category,
        categoryDisplayName: categoryDisplayName,
      ),
    );
  }

  @override
  State<AdhkarAudioPlayerSheet> createState() => _AdhkarAudioPlayerSheetState();
}

class _AdhkarAudioPlayerSheetState extends State<AdhkarAudioPlayerSheet> {
  final AdhkarAudioController _controller = AdhkarAudioController.instance;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChange);
  }

  void _onControllerChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Note: Do NOT stop or dispose the player here!
    // This allows audio to keep playing seamlessly in the background and when screen is locked.
    _controller.removeListener(_onControllerChange);
    super.dispose();
  }

  Future<void> _playReciter(AdhkarReciter reciter) async {
    try {
      await _controller.playReciter(
        reciter: reciter,
        category: widget.category,
        categoryDisplayName: widget.categoryDisplayName,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر تشغيل الصوت: $e', style: GoogleFonts.rubik(fontSize: 13)),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _togglePlayPause() async {
    try {
      await _controller.togglePlayPause(
        category: widget.category,
        categoryDisplayName: widget.categoryDisplayName,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تعذر تشغيل الصوت: $e', style: GoogleFonts.rubik(fontSize: 13)),
            backgroundColor: AppColors.error,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF16251E) : const Color(0xFFFAF7F0);
    final isPlaying = _controller.isPlaying;
    final isLoading = _controller.isLoading;
    final selectedReciter = _controller.selectedReciter;
    final duration = _controller.duration;
    final position = _controller.position;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.headphones_rounded, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الاستماع إلى ${widget.categoryDisplayName}',
                      style: GoogleFonts.rubik(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'صوت خاشع ومستمر في الخلفية وعند قفل الهاتف',
                      style: GoogleFonts.rubik(fontSize: 11.5, color: AppColors.textSecondaryLight),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Active Playing Card / Player Controls
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1E352A), const Color(0xFF16251E)]
                    : [const Color(0xFFE8F2EC), const Color(0xFFF7FAF8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: isDark ? 0.3 : 0.15),
              ),
            ),
            child: Column(
              children: [
                // Reciter Info
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.record_voice_over_rounded, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedReciter.name,
                            style: GoogleFonts.rubik(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            selectedReciter.description,
                            style: GoogleFonts.rubik(
                              fontSize: 11,
                              color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (isPlaying)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.graphic_eq_rounded, color: AppColors.primary, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              'يعمل الآن',
                              style: GoogleFonts.rubik(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Slider & Time
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3.5,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: isDark ? Colors.white12 : Colors.black12,
                    thumbColor: AppColors.primary,
                  ),
                  child: Slider(
                    value: position.inMilliseconds
                        .clamp(0, duration.inMilliseconds > 0 ? duration.inMilliseconds : 0)
                        .toDouble(),
                    max: (duration.inMilliseconds > 0 ? duration.inMilliseconds : 1).toDouble(),
                    onChanged: (val) {
                      _controller.seekTo(Duration(milliseconds: val.toInt()));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(position),
                        style: GoogleFonts.rubik(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                      ),
                      Text(
                        _formatDuration(duration),
                        style: GoogleFonts.rubik(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Playback Controls (10s back, Play/Pause, 10s fwd)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.replay_10_rounded, size: 26),
                      color: isDark ? Colors.white70 : AppColors.primary,
                      onPressed: () => _controller.seekBy(-10),
                    ),
                    const SizedBox(width: 14),
                    InkWell(
                      onTap: isLoading ? null : _togglePlayPause,
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                              )
                            : Icon(
                                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    IconButton(
                      icon: const Icon(Icons.forward_10_rounded, size: 26),
                      color: isDark ? Colors.white70 : AppColors.primary,
                      onPressed: () => _controller.seekBy(10),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Sheikh Selection List
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'قائمة الشيوخ المعتمدين:',
              style: GoogleFonts.rubik(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white70 : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),

          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 250),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: kAdhkarReciters.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final reciter = kAdhkarReciters[index];
                final isCurrent = reciter.id == selectedReciter.id;

                return InkWell(
                  onTap: () => _playReciter(reciter),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12)
                          : (isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCurrent
                            ? AppColors.primary.withValues(alpha: 0.6)
                            : (isDark ? Colors.white10 : Colors.black12),
                        width: isCurrent ? 1.5 : 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppColors.primary
                                : (isDark ? Colors.white12 : const Color(0xFFF0EBE1)),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isCurrent && isPlaying ? Icons.volume_up_rounded : Icons.person_rounded,
                            color: isCurrent ? Colors.white : (isDark ? Colors.white70 : AppColors.primary),
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reciter.name,
                                style: GoogleFonts.rubik(
                                  fontSize: 13.5,
                                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                                  color: isCurrent
                                      ? AppColors.primary
                                      : (isDark ? Colors.white : const Color(0xFF1B3227)),
                                ),
                              ),
                              Text(
                                reciter.description,
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isCurrent)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isPlaying ? 'يعمل الآن' : 'محدد تلقائياً',
                              style: GoogleFonts.rubik(
                                fontSize: 10,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
