import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/prayer_times_cubit.dart';
import '../cubit/prayer_times_state.dart';
import '../screens/prayer_alerts_status_screen.dart';
import 'prayer_settings_sheet.dart';

class PrayerTimesCard extends StatelessWidget {
  final VoidCallback? onOpenSettings;

  const PrayerTimesCard({
    super.key,
    this.onOpenSettings,
  });

  String _formatDuration(Duration d) {
    if (d.isNegative) return '00:00:00';
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
      builder: (context, state) {
        if (state is PrayerTimesLoading || state is PrayerTimesInitial) {
          return Container(
            height: 200,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF13251C) : const Color(0xFFF3ECE0),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
          );
        }

        if (state is PrayerTimesError) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF221515) : const Color(0xFFFDF0EF),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.message,
                    style: GoogleFonts.rubik(fontSize: 13, color: AppColors.error),
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<PrayerTimesCubit>().loadPrayerTimes(forceRefresh: true),
                  child: Text('إعادة المحاولة', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }

        final loaded = state as PrayerTimesLoaded;
        final timings = loaded.timings;
        final next = loaded.nextPrayer;
        final displayItems = timings.getDisplayList();

        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: isDark
                  ? [
                      const Color(0xFF132B20),
                      const Color(0xFF0D1E16),
                    ]
                  : [
                      const Color(0xFF083B29),
                      const Color(0xFF0E543B),
                    ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Bar: Next Prayer countdown & Location badge with Settings Gear
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 11, 16, 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Right: Next prayer title and countdown
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.25),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.mosque_rounded,
                                  color: AppColors.accent,
                                  size: 17,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'صلاة ${next.arabicName} بعد:',
                                  style: GoogleFonts.rubik(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _formatDuration(loaded.remaining),
                                  style: GoogleFonts.rubik(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: AppColors.accent.withValues(alpha: 0.4),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    next.formattedTime,
                                    style: GoogleFonts.rubik(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Left: Location badge & Settings Gear Icon
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: onOpenSettings ?? () => PrayerSettingsSheet.show(context),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 14),
                                    const SizedBox(width: 4),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 130),
                                      child: Text(
                                        timings.city,
                                        style: GoogleFonts.rubik(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Settings Gear Icon
                            InkWell(
                              onTap: onOpenSettings ?? () => PrayerSettingsSheet.show(context),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.settings_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          timings.hijriDate,
                          style: GoogleFonts.rubik(
                            fontSize: 10.5,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Horizontal 6-Prayer Strip (Expanded without overflows)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: displayItems.map((item) {
                    final isHighlighted = item.isNext;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onLongPress: () {
                              HapticFeedback.mediumImpact();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const PrayerAlertsStatusScreen(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
                              decoration: BoxDecoration(
                                color: isHighlighted
                                    ? AppColors.accent.withValues(alpha: 0.28)
                                    : (item.isCurrent
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.transparent),
                                borderRadius: BorderRadius.circular(10),
                                border: isHighlighted
                                    ? Border.all(color: AppColors.accent.withValues(alpha: 0.6), width: 1.2)
                                    : null,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 15,
                                    color: isHighlighted ? AppColors.accent : Colors.white70,
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.arabicName,
                                      style: GoogleFonts.rubik(
                                        fontSize: 10.5,
                                        fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w500,
                                        color: isHighlighted ? AppColors.accent : Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      item.formattedTime,
                                      style: GoogleFonts.rubik(
                                        fontSize: 9,
                                        color: isHighlighted ? Colors.white : Colors.white60,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Bottom Notification Status / Toggles Bar (Flexible & Fitted)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                child: Row(
                  children: [
                    // Pre-Prayer 15m alert badge
                    Expanded(
                      child: InkWell(
                        onTap: () => context.read<PrayerTimesCubit>().togglePreAlert(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: loaded.enablePreAlert
                                ? AppColors.accent.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: loaded.enablePreAlert
                                  ? AppColors.accent.withValues(alpha: 0.4)
                                  : Colors.white12,
                              width: 0.8,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  loaded.enablePreAlert
                                      ? Icons.alarm_on_rounded
                                      : Icons.alarm_off_rounded,
                                  size: 14,
                                  color: loaded.enablePreAlert ? AppColors.accent : Colors.white60,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  loaded.enablePreAlert
                                      ? 'تنبيه قبل الصلاة بـ 15 د'
                                      : 'التنبيه المسبق معطل',
                                  style: GoogleFonts.rubik(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: loaded.enablePreAlert ? Colors.white : Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // Azan Alert Toggle
                    Expanded(
                      child: InkWell(
                        onTap: () => context.read<PrayerTimesCubit>().toggleAzan(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: loaded.enableAzan
                                ? AppColors.accent.withValues(alpha: 0.22)
                                : Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: loaded.enableAzan
                                  ? AppColors.accent.withValues(alpha: 0.4)
                                  : Colors.white12,
                              width: 0.8,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  loaded.enableAzan
                                      ? Icons.volume_up_rounded
                                      : Icons.volume_off_rounded,
                                  size: 14,
                                  color: loaded.enableAzan ? AppColors.accent : Colors.white60,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  loaded.enableAzan ? 'الأذان مفعّل' : 'الأذان صامت',
                                  style: GoogleFonts.rubik(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: loaded.enableAzan ? Colors.white : Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
