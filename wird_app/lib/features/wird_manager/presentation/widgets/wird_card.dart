import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
import 'wird_deletion_spiritual_dialog.dart';

class WirdCard extends StatelessWidget {
  final WirdEntity wird;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;
  final bool enableDismissible;

  const WirdCard({
    super.key,
    required this.wird,
    required this.onToggle,
    this.onDelete,
    this.onTap,
    this.enableDismissible = false,
  });

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'quran':
        return Icons.menu_book_rounded;
      case 'sleep':
        return Icons.bedtime_rounded;
      case 'youtube':
        return Icons.play_circle_fill_rounded;
      case 'reading':
        return Icons.auto_stories_rounded;
      case 'hadith':
        return Icons.format_quote_rounded;
      default:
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
      default:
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
              // Type Icon Tile
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.success.withValues(alpha: 0.18)
                      : iconColor.withValues(alpha: isDark ? 0.3 : 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isCompleted ? Icons.check_circle_rounded : _getTypeIcon(wird.type),
                  color: isCompleted ? AppColors.success : iconColor,
                  size: 26,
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
                              'إقرار معلّق',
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
                                  ? 'منجز اليوم: من ص ${wird.todayStartPage} إلى ص ${wird.todayEndPage}'
                                  : 'المقرر اليوم: من ص ${wird.todayStartPage} إلى ص ${wird.todayEndPage}',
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
                                  ? 'بعد صلاة ${wird.prayerName ?? 'الفجر'}'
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
                            '(${wird.selectedDays.length} أيام)',
                            style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Completion check circle button
              GestureDetector(
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: isCompleted ? AppColors.success : Colors.grey.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: isCompleted ? Colors.white : Colors.transparent,
                    size: 22,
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
