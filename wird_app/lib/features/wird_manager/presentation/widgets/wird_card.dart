import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
import 'wird_deletion_spiritual_dialog.dart';

class WirdCard extends StatelessWidget {
  final WirdEntity wird;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onOptionsTap;
  final bool enableDismissible;

  const WirdCard({
    super.key,
    required this.wird,
    required this.onToggle,
    this.onDelete,
    this.onTap,
    this.onLongPress,
    this.onOptionsTap,
    this.enableDismissible = false,
  });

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
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted = wird.isCompletedToday;
    final iconColor = _getTypeColor(wird.type);
    final cardColor = isDark ? AppColors.surfaceDark : AppColors.white;

    final cardContent = GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress ?? onOptionsTap,
      child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isCompleted
                ? (isDark ? const Color(0xFF10241A) : const Color(0xFFF1F8F0))
                : cardColor,
            borderRadius: BorderRadius.circular(20),
            border: wird.pendingPhysicalPledge
                ? Border.all(color: AppColors.accent, width: 1.5)
                : null,
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : AppColors.primary.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Type Icon Tile (Always preserves the specific wird type identity)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isCompleted ? (isDark ? 0.15 : 0.08) : (isDark ? 0.28 : 0.12)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _getTypeIcon(wird.type),
                  color: isCompleted ? iconColor.withValues(alpha: 0.55) : iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            wird.title,
                            style: GoogleFonts.rubik(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              decoration: isCompleted ? TextDecoration.lineThrough : null,
                              color: isCompleted
                                  ? Colors.grey
                                  : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight),
                            ),
                          ),
                        ),
                        if (wird.pendingPhysicalPledge) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              context.tr('pending_pledge_badge'),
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
                    const SizedBox(height: 5),

                    // Quran Pages Info or Units
                    if (wird.type == 'quran') ...[
                      Row(
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            size: 14,
                            color: isCompleted ? AppColors.success : AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              isCompleted
                                  ? '${context.tr('completed_range_prefix')} ${wird.todayStartPage} ${context.tr('to_page_short')} ${wird.todayEndPage}'
                                  : '${context.tr('scheduled_range_prefix')} ${wird.todayStartPage} ${context.tr('to_page_short')} ${wird.todayEndPage}',
                              style: GoogleFonts.rubik(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isCompleted ? AppColors.success : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],

                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 13,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              wird.scheduleType == 'prayer_linked'
                                  ? '${context.tr('after_prayer')} ${wird.prayerName ?? context.tr('fajr')}'
                                  : (wird.fixedTime ?? '08:00'),
                              style: GoogleFonts.rubik(
                                fontSize: 11.5,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${wird.targetUnits} ${wird.unitLabel}',
                            style: GoogleFonts.rubik(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                        if (wird.frequency == 'custom_days')
                          Text(
                            '(${wird.selectedDays.length} ${context.tr('days_unit')})',
                            style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              if (onOptionsTap != null) ...[
                IconButton(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 19,
                    color: isDark ? Colors.white38 : Colors.grey.shade500,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  tooltip: context.tr('wird_options'),
                  onPressed: onOptionsTap,
                ),
                const SizedBox(width: 4),
              ],

              // High-affordance Interactive Completion Checkbox (Min 44x44 touch target)
              Semantics(
                button: true,
                checked: isCompleted,
                label: isCompleted ? context.tr('wird_done_accessibility') : context.tr('wird_todo_accessibility'),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onToggle,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? AppColors.primary
                              : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.03)),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCompleted
                                ? AppColors.primary
                                : (isDark ? Colors.white30 : AppColors.primary.withValues(alpha: 0.3)),
                            width: 1.8,
                          ),
                          boxShadow: isCompleted
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                          child: isCompleted
                              ? const Icon(
                                  Icons.check_rounded,
                                  key: ValueKey('completed'),
                                  color: Colors.white,
                                  size: 19,
                                )
                              : const SizedBox.shrink(key: ValueKey('incomplete')),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );

    if (!enableDismissible || onDelete == null) {
      return cardContent;
    }

    return Dismissible(
      key: Key('wird_${wird.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 28),
      ),
      confirmDismiss: (direction) async {
        bool confirmed = false;
        await WirdDeletionSpiritualDialog.show(
          context,
          wird: wird,
          onConfirmDelete: () {
            confirmed = true;
          },
        );
        return confirmed;
      },
      onDismissed: (_) => onDelete?.call(),
      child: cardContent,
    );
  }
}
