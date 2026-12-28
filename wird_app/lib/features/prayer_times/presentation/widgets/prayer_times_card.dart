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
      buildWhen: (previous, current) {
        if (previous.runtimeType != current.runtimeType) return true;
        if (previous is PrayerTimesLoaded && current is PrayerTimesLoaded) {
          return previous.timings != current.timings ||
              previous.nextPrayer.arabicName != current.nextPrayer.arabicName ||
              previous.nextPrayer.formattedTime != current.nextPrayer.formattedTime ||
              previous.enableAzan != current.enableAzan ||
              previous.enablePreAlert != current.enablePreAlert ||
              previous.enabledAzanPrayers != current.enabledAzanPrayers;
        }
        return true;
      },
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
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Right: Next prayer title and countdown
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.25),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.mosque_rounded,
                                  color: AppColors.accent,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'صلاة ${next.arabicName} بعد:',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.rubik(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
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
                                BlocSelector<PrayerTimesCubit, PrayerTimesState, Duration>(
                                  selector: (s) => s is PrayerTimesLoaded ? s.remaining : loaded.remaining,
                                  builder: (context, remaining) {
                                    return Text(
                                      _formatDuration(remaining),
                                      style: GoogleFonts.rubik(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 1.0,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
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
                                      fontSize: 11,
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
                    Flexible(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: InkWell(
                                  onTap: onOpenSettings ?? () => PrayerSettingsSheet.show(context),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.location_on_rounded, color: AppColors.accent, size: 13),
                                        const SizedBox(width: 3),
                                        Flexible(
                                          child: Text(
                                            timings.city,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.rubik(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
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
                                    size: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            timings.hijriDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.rubik(
                              fontSize: 10.5,
                              color: Colors.white60,
                            ),
                          ),
                        ],
                      ),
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

              // Bottom Notification Status / Toggles Bar (Uniform & Balanced)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 7, 12, 24),
                child: Row(
                  children: [
                    // Pre-Prayer 15m alert badge
                    Expanded(
                      child: InkWell(
                        onTap: () => context.read<PrayerTimesCubit>().togglePreAlert(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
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
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                loaded.enablePreAlert
                                    ? Icons.alarm_on_rounded
                                    : Icons.alarm_off_rounded,
                                size: 14,
                                color: loaded.enablePreAlert ? AppColors.accent : Colors.white60,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  loaded.enablePreAlert
                                      ? 'قبل الصلاة بـ ${context.read<PrayerTimesCubit>().service.preAlertMinutes} د'
                                      : 'التنبيه المسبق معطل',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.rubik(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: loaded.enablePreAlert ? Colors.white : Colors.white60,
                                  ),
                                ),
                              ),
                            ],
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
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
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
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                loaded.enableAzan
                                    ? Icons.volume_up_rounded
                                    : Icons.volume_off_rounded,
                                size: 14,
                                color: loaded.enableAzan ? AppColors.accent : Colors.white60,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  loaded.enableAzan ? 'الأذان مفعّل' : 'الأذان صامت',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.rubik(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: loaded.enableAzan ? Colors.white : Colors.white60,
                                  ),
                                ),
                              ),
                            ],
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
