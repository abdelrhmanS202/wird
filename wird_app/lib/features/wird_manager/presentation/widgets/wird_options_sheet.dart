import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/url_helper.dart';
import '../../../adhkar/presentation/screens/adhkar_screen.dart';
import '../../../adhkar/presentation/widgets/adhkar_audio_player_sheet.dart';
import '../../../hadith/presentation/screens/hadith_reader_screen.dart';
import '../../../reading/presentation/screens/book_reading_screen.dart';
import '../../../sleep/presentation/screens/sleep_wird_screen.dart';
import '../../../quran/presentation/screens/quran_screen.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import '../screens/all_wirds_screen.dart';
import 'add_wird_sheet.dart';
import 'physical_mushaf_dialog.dart';

class WirdOptionsSheet extends StatelessWidget {
  final WirdEntity wird;

  const WirdOptionsSheet({super.key, required this.wird});

  static void show(BuildContext context, {required WirdEntity wird}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => WirdOptionsSheet(wird: wird),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.white;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header: Icon + Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _getTypeColor(wird.type).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _getTypeIcon(wird.type),
                  color: _getTypeColor(wird.type),
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wird.title,
                      style: GoogleFonts.rubik(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      wird.type == 'quran'
                          ? '${context.tr('required_today_prefix')} ${wird.todayStartPage} ${context.tr('to_page_short')} ${wird.todayEndPage} (${wird.targetUnits} ${context.tr('pages')})'
                          : '${wird.targetUnits} ${wird.unitLabel}',
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // IF QURAN WIRD: OFFER THE 2 CHOICES (App Mushaf vs My Physical Mushaf)
          if (wird.type == 'quran') ...[
            Text(
              context.tr('choose_quran_method'),
              style: GoogleFonts.rubik(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // 1. IN-APP MUSHAF OPTION
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.auto_stories_rounded,
              iconColor: AppColors.primary,
              title: context.tr('in_app_mushaf_title'),
              subtitle: context.tr('in_app_mushaf_sub'),
              badge: context.tr('smart_tracking_badge'),
              onTap: () {
                Navigator.pop(context); // Close sheet
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuranScreen(
                      initialPage: wird.currentPage,
                      wirdId: wird.id,
                      targetUnits: wird.targetUnits,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // 2. PHYSICAL MUSHAF OPTION
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.book_rounded,
              iconColor: const Color(0xFF2E7D32),
              title: context.tr('physical_mushaf_title'),
              subtitle: context.tr('physical_mushaf_sub'),
              badge: context.tr('oath_pledge_badge'),
              onTap: () {
                Navigator.pop(context); // Close sheet
                PhysicalMushafDialog.show(context, wird: wird);
              },
            ),
          ] else if (wird.type == 'youtube') ...[
            // YOUTUBE WIRD VIEW
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.link_rounded, color: Color(0xFFE53935)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          wird.mediaLink ?? context.tr('no_youtube_link'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(fontSize: 13, color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await UrlHelper.launchMediaUrl(context, wird.mediaLink);
                    },
                    icon: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
                    label: Text(
                      context.tr('open_in_youtube'),
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      context.read<WirdCubit>().toggleComplete(wird.id);
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                      size: 20,
                    ),
                    label: Text(
                      wird.isCompletedToday ? context.tr('unmark_wird') : context.tr('confirm_watch_done'),
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wird.isCompletedToday ? Colors.grey : AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (wird.type == 'sleep' ||
              wird.title.contains('نوم') ||
              wird.title.contains('السكينة')) ...[
            // SLEEP & SERENITY WIRD VIEW
            Text(
              context.tr('choose_sleep_method'),
              style: GoogleFonts.rubik(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // 1. Dedicated Sleep Screen
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.nightlight_round,
              iconColor: const Color(0xFF3F51B5),
              title: context.tr('sleep_mode_title'),
              subtitle: context.tr('sleep_mode_sub'),
              badge: context.tr('offline_interactive_badge'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  SleepWirdScreen.route(linkedWirdId: wird.id),
                );
              },
            ),
            const SizedBox(height: 12),

            // 2. Direct Toggle
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<WirdCubit>().toggleComplete(wird.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(
                  wird.isCompletedToday ? context.tr('unmark_sleep_wird') : context.tr('confirm_sleep_done'),
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: wird.isCompletedToday ? Colors.grey : const Color(0xFF3F51B5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ] else if (wird.type == 'hadith' ||
              wird.title.contains('حديث') ||
              wird.title.contains('رياض') ||
              wird.title.contains('الأربعين') ||
              wird.title.contains('صحيح') ||
              wird.title.contains('نبوي')) ...[
            // HADITH WIRD VIEW
            Text(
              context.tr('choose_hadith_method'),
              style: GoogleFonts.rubik(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // 1. Hadith Reader Screen
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.format_quote_rounded,
              iconColor: const Color(0xFF8E24AA),
              title: context.tr('hadith_reader_title'),
              subtitle: '${context.tr('hadith_reader_sub_prefix')}${wird.targetUnits} ${context.tr('hadith_reader_sub_suffix')}',
              badge: context.tr('offline_tashkeel_badge'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  HadithReaderScreen.route(
                    linkedWirdId: wird.id,
                    targetUnits: wird.targetUnits,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // 2. Direct Toggle
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<WirdCubit>().toggleComplete(wird.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(
                  wird.isCompletedToday ? context.tr('unmark_hadith_wird') : context.tr('confirm_hadith_done'),
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: wird.isCompletedToday ? Colors.grey : const Color(0xFF8E24AA),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ] else if (wird.type == 'reading' ||
              wird.title.contains('قراءة') ||
              wird.title.contains('كتاب') ||
              wird.title.contains('كتب')) ...[
            // BOOK READING WIRD VIEW
            Text(
              context.tr('choose_reading_method'),
              style: GoogleFonts.rubik(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // 1. Book Reading Screen
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.auto_stories_rounded,
              iconColor: const Color(0xFF1E88E5),
              title: context.tr('book_reading_title'),
              subtitle: '${context.tr('book_reading_sub_prefix')} ${wird.targetUnits} ${context.tr('book_reading_sub_suffix')}',
              badge: context.tr('interactive_library_badge'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  BookReadingScreen.route(
                    linkedWirdId: wird.id,
                    targetPages: wird.targetUnits,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // 2. Direct Toggle
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<WirdCubit>().toggleComplete(wird.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(
                  wird.isCompletedToday ? context.tr('unmark_reading_wird') : context.tr('confirm_reading_done'),
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: wird.isCompletedToday ? Colors.grey : const Color(0xFF1E88E5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ] else if (wird.type == 'adhkar' ||
              wird.title.contains('أذكار') ||
              wird.title.contains('اذكار') ||
              wird.title.contains('الصباح والمساء')) ...[
            // ADHKAR WIRD VIEW
            Text(
              context.tr('choose_adhkar_method'),
              style: GoogleFonts.rubik(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),

            // 1. Interactive Offline Adhkar Reader
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.auto_awesome_rounded,
              iconColor: AppColors.primary,
              title: context.tr('adhkar_reader_title'),
              subtitle: context.tr('adhkar_reader_sub'),
              badge: context.tr('offline_interactive_badge'),
              onTap: () {
                Navigator.pop(context);
                final isMasaa = wird.title.contains('المساء') || wird.title.contains('مساء');
                Navigator.push(
                  context,
                  AdhkarScreen.route(
                    initialCategory: isMasaa ? 'masaa' : 'sabah',
                    linkedWirdId: wird.id,
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // 2. Sheikh Audio Player (In-App Audio)
            _buildOptionCard(
              context: context,
              isDark: isDark,
              cardBg: cardBg,
              icon: Icons.headphones_rounded,
              iconColor: AppColors.primary,
              title: context.tr('adhkar_audio_title'),
              subtitle: context.tr('adhkar_audio_sub'),
              badge: context.tr('built_in_audio_badge'),
              onTap: () {
                Navigator.pop(context);
                final isMasaa = wird.title.contains('المساء') || wird.title.contains('مساء');
                AdhkarAudioPlayerSheet.show(
                  context,
                  category: isMasaa ? 'masaa' : 'sabah',
                  categoryDisplayName: isMasaa ? context.tr('masaa_adhkar') : context.tr('sabah_adhkar'),
                );
              },
            ),
            const SizedBox(height: 14),

            // 3. Direct Completion Toggle Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<WirdCubit>().toggleComplete(wird.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(
                  wird.isCompletedToday ? context.tr('unmark_wird_today') : context.tr('mark_wird_done_today'),
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: wird.isCompletedToday ? Colors.grey : AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ] else ...[
            // GENERIC WIRD TOGGLE
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  context.read<WirdCubit>().toggleComplete(wird.id);
                  Navigator.pop(context);
                },
                icon: Icon(
                  wird.isCompletedToday ? Icons.cancel_outlined : Icons.check_circle_rounded,
                  size: 20,
                ),
                label: Text(
                  wird.isCompletedToday ? context.tr('unmark_wird_today') : context.tr('mark_wird_done_today'),
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: wird.isCompletedToday ? Colors.grey : AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],

          const Divider(height: 24),

          // Direct Actions: Edit Current Wird or View All Wirds
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    AddWirdSheet.show(
                      context,
                      existingWird: wird,
                      initialType: wird.type,
                      onSave: ({
                        required String title,
                        required String type,
                        required String scheduleType,
                        String? fixedTime,
                        String? prayerName,
                        int offsetMinutes = 0,
                        int preAlarmMinutes = 10,
                        String sleepGuardMode = 'auto_block',
                        int sleepSnoozeMinutes = 10,
                        int targetUnits = 1,
                        String unitLabel = 'صفحة',
                        String frequency = 'daily',
                        List<int> selectedDays = const [],
                        String durationPlan = 'lifetime',
                        String? mediaLink,
                        int currentPage = 1,
                      }) {
                        context.read<WirdCubit>().updateExistingWird(
                              wirdId: wird.id,
                              title: title,
                              type: type,
                              scheduleType: scheduleType,
                              fixedTime: fixedTime,
                              prayerName: prayerName,
                              offsetMinutes: offsetMinutes,
                              preAlarmMinutes: preAlarmMinutes,
                              sleepGuardMode: sleepGuardMode,
                              sleepSnoozeMinutes: sleepSnoozeMinutes,
                              targetUnits: targetUnits,
                              unitLabel: unitLabel,
                              frequency: frequency,
                              selectedDays: selectedDays,
                              durationPlan: durationPlan,
                              mediaLink: mediaLink,
                              currentPage: currentPage,
                            );
                      },
                    );
                  },
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: Text(
                    context.tr('edit_wird_btn'),
                    style: GoogleFonts.rubik(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AllWirdsScreen()),
                    );
                  },
                  icon: const Icon(Icons.format_list_bulleted_rounded, size: 16),
                  label: Text(
                    context.tr('all_wirds_btn'),
                    style: GoogleFonts.rubik(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? Colors.white70 : AppColors.textSecondaryLight,
                    side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'quran':
        return Icons.menu_book_rounded;
      case 'adhkar':
        return Icons.auto_awesome_rounded;
      case 'sleep':
        return Icons.bedtime_rounded;
      case 'youtube':
        return Icons.play_circle_fill_rounded;
      case 'reading':
        return Icons.auto_stories_rounded;
      case 'hadith':
        return Icons.format_quote_rounded;
      default:
        if (wird.title.contains('أذكار') || wird.title.contains('اذكار')) {
          return Icons.auto_awesome_rounded;
        }
        if (wird.title.contains('حديث') || wird.title.contains('رياض')) {
          return Icons.format_quote_rounded;
        }
        if (wird.title.contains('نوم') || wird.title.contains('سكينة')) {
          return Icons.bedtime_rounded;
        }
        if (wird.title.contains('قراءة') || wird.title.contains('كتاب')) {
          return Icons.auto_stories_rounded;
        }
        return Icons.check_circle_rounded;
    }
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'sleep':
        return const Color(0xFF3F51B5);
      case 'youtube':
        return const Color(0xFFE53935);
      case 'reading':
        return const Color(0xFF1E88E5);
      case 'hadith':
        return const Color(0xFF8E24AA);
      case 'adhkar':
        return AppColors.accent;
      default:
        if (wird.title.contains('أذكار') || wird.title.contains('اذكار')) {
          return AppColors.accent;
        }
        if (wird.title.contains('حديث') || wird.title.contains('رياض')) {
          return const Color(0xFF8E24AA);
        }
        if (wird.title.contains('نوم') || wird.title.contains('سكينة')) {
          return const Color(0xFF3F51B5);
        }
        if (wird.title.contains('قراءة') || wird.title.contains('كتاب')) {
          return const Color(0xFF1E88E5);
        }
        return AppColors.primary;
    }
  }

  Widget _buildOptionCard({
    required BuildContext context,
    required bool isDark,
    required Color cardBg,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String badge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: iconColor.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: iconColor.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.rubik(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: iconColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.rubik(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: iconColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.rubik(
                      fontSize: 12,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
