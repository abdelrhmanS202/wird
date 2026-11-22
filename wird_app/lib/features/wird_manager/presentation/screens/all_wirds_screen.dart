import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
import '../cubit/wird_cubit.dart';
import '../cubit/wird_state.dart';
import '../widgets/add_wird_sheet.dart';
import '../widgets/wird_deletion_spiritual_dialog.dart';
import '../widgets/wird_options_sheet.dart';

class AllWirdsScreen extends StatefulWidget {
  const AllWirdsScreen({super.key});

  static MaterialPageRoute route() =>
      MaterialPageRoute(builder: (_) => const AllWirdsScreen());

  @override
  State<AllWirdsScreen> createState() => _AllWirdsScreenState();
}

class _AllWirdsScreenState extends State<AllWirdsScreen> {
  String _selectedFilter = 'all';

  final List<Map<String, dynamic>> _filters = const [
    {'id': 'all', 'label': 'جميع الأوراد', 'icon': Icons.apps_rounded},
    {'id': 'quran', 'label': 'القرآن والتلاوة', 'icon': Icons.menu_book_rounded},
    {'id': 'sleep', 'label': 'ورد النوم', 'icon': Icons.bedtime_rounded},
    {'id': 'custom', 'label': 'أذكار وتسبيح', 'icon': Icons.favorite_rounded},
    {'id': 'hadith', 'label': 'الحديث والسنّة', 'icon': Icons.format_quote_rounded},
    {'id': 'youtube', 'label': 'يوتيوب ودروس', 'icon': Icons.play_circle_fill_rounded},
    {'id': 'reading', 'label': 'قراءة الكتب', 'icon': Icons.auto_stories_rounded},
  ];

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

  String _getFrequencyLabel(WirdEntity wird) {
    if (wird.frequency == 'daily') {
      return 'يومياً';
    } else if (wird.frequency == 'every_other_day') {
      return 'يوم بعد يوم (يوم ويوم)';
    } else if (wird.frequency == 'custom_days') {
      return 'أيام محددة أسبوعياً (${wird.selectedDays.length} أيام)';
    } else if (wird.frequency == 'weekly') {
      return 'أسبوعياً';
    }
    return 'مستمر';
  }

  void _openEditWird(BuildContext context, WirdEntity wird) {
    AddWirdSheet.show(
      context,
      existingWird: wird,
      onSave: ({
        required String title,
        required String type,
        required String scheduleType,
        String? fixedTime,
        String? prayerName,
        int offsetMinutes = 0,
        int preAlarmMinutes = 10,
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
          targetUnits: targetUnits,
          unitLabel: unitLabel,
          frequency: frequency,
          selectedDays: selectedDays,
          durationPlan: durationPlan,
          mediaLink: mediaLink,
          currentPage: currentPage,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم حفظ وتعديل الورد بنجاح ✨', style: GoogleFonts.rubik()),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }

  void _confirmClearAllWirds(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.error),
            const SizedBox(width: 8),
            Text('مسح جميع الأوراد', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
        content: Text(
          'هل تريد بالتأكيد مسح كافة الأوراد الحالية وإعادة تعيين القائمة بالكامل في الداتابيز؟',
          style: GoogleFonts.rubik(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<WirdCubit>().clearAllWirds();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('تم مسح جميع الأوراد من الداتابيز بنجاح', style: GoogleFonts.rubik()),
                  backgroundColor: AppColors.error,
                ),
              );
            },
            child: Text('مسح الكل', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteWird(BuildContext context, WirdEntity wird) {
    WirdDeletionSpiritualDialog.show(
      context,
      wird: wird,
      onConfirmDelete: () {
        context.read<WirdCubit>().removeWird(wird.id);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;

    return Scaffold(
      backgroundColor: isDark ? AppColors.scaffoldDark : const Color(0xFFF8F5EE),
      appBar: AppBar(
        title: Text(
          'قائمة جميع الأوراد والسنن',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.error),
            tooltip: 'مسح جميع الأوراد (إعادة ضبط الداتابيز)',
            onPressed: () => _confirmClearAllWirds(context),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.accent),
            tooltip: 'إضافة ورد جديد',
            onPressed: () {
              AddWirdSheet.show(
                context,
                initialType: 'quran',
                onSave: ({
                  required String title,
                  required String type,
                  required String scheduleType,
                  String? fixedTime,
                  String? prayerName,
                  int offsetMinutes = 0,
                  int preAlarmMinutes = 10,
                  int targetUnits = 1,
                  String unitLabel = 'صفحة',
                  String frequency = 'daily',
                  List<int> selectedDays = const [],
                  String durationPlan = 'lifetime',
                  String? mediaLink,
                  int currentPage = 1,
                }) {
                  context.read<WirdCubit>().addNewWird(
                    title: title,
                    type: type,
                    scheduleType: scheduleType,
                    fixedTime: fixedTime,
                    prayerName: prayerName,
                    offsetMinutes: offsetMinutes,
                    preAlarmMinutes: preAlarmMinutes,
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
          ),
        ],
      ),
      body: BlocBuilder<WirdCubit, WirdState>(
        builder: (context, state) {
          if (state is WirdLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is! WirdLoaded) {
            return const SizedBox.shrink();
          }

          final allWirds = state.wirds;
          final dueTodayCount = allWirds.where((w) => w.isDueToday).length;
          final completedTodayCount = allWirds.where((w) => w.isCompletedToday).length;

          // Filter wirds
          final filteredWirds = _selectedFilter == 'all'
              ? allWirds
              : allWirds.where((w) => w.type == _selectedFilter).toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Top Stats Banner
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF0F3123), const Color(0xFF082017)]
                            : [AppColors.primary, const Color(0xFF0D533A)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatColumn('إجمالي الأوراد', '${allWirds.length}', Icons.format_list_bulleted_rounded),
                        Container(width: 1, height: 36, color: Colors.white24),
                        _buildStatColumn('مقررة لليوم', '$dueTodayCount', Icons.today_rounded),
                        Container(width: 1, height: 36, color: Colors.white24),
                        _buildStatColumn('أُنجزت اليوم', '$completedTodayCount', Icons.check_circle_rounded),
                      ],
                    ),
                  ),
                ),
              ),

              // Filter Chips
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _filters.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = _filters[index];
                      final isSelected = _selectedFilter == item['id'];

                      return GestureDetector(
                        onTap: () => setState(() => _selectedFilter = item['id'] as String),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.accent : cardBg,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.accent.withValues(alpha: 0.3),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item['icon'] as IconData,
                                size: 16,
                                color: isSelected ? AppColors.primary : Colors.grey,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                item['label'] as String,
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? AppColors.primary : (isDark ? Colors.white70 : Colors.black87),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Wirds List
              if (filteredWirds.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 54, color: Colors.grey.withValues(alpha: 0.5)),
                        const SizedBox(height: 12),
                        Text(
                          'لا توجد أوراد مسجلة في هذا القسم',
                          style: GoogleFonts.rubik(fontSize: 15, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final wird = filteredWirds[index];
                        final isDueToday = wird.isDueToday;
                        final isCompletedToday = wird.isCompletedToday;
                        final typeColor = _getTypeColor(wird.type);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDueToday
                                  ? typeColor.withValues(alpha: 0.35)
                                  : Colors.grey.withValues(alpha: 0.15),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Type Icon + Title + Due Status Badge
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: typeColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      _getTypeIcon(wird.type),
                                      color: typeColor,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          wird.title,
                                          style: GoogleFonts.rubik(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? Colors.white : AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          wird.type == 'quran'
                                              ? 'الحصة المقررة: ${wird.targetUnits} صفحة (الصفحة الحالية: ${wird.currentPage})'
                                              : (wird.type == 'sleep'
                                                  ? 'هدف النوم: ${wird.targetUnits} ساعات نوم (يبدأ الحظر قبلها بـ ${wird.preAlarmMinutes} د)'
                                                  : 'الكمية: ${wird.targetUnits} ${wird.unitLabel}'),
                                          style: GoogleFonts.rubik(
                                            fontSize: 12,
                                            color: isDark ? Colors.white60 : Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Due Badge (مقرر اليوم / يوم استراحة)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isDueToday
                                          ? (isCompletedToday
                                              ? AppColors.success.withValues(alpha: 0.15)
                                              : AppColors.primary.withValues(alpha: 0.12))
                                          : const Color(0xFFE65100).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isDueToday
                                            ? (isCompletedToday ? AppColors.success : AppColors.primary)
                                            : const Color(0xFFE65100),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          isDueToday
                                              ? (isCompletedToday ? Icons.check_circle_rounded : Icons.schedule_rounded)
                                              : Icons.nightlife_rounded,
                                          size: 13,
                                          color: isDueToday
                                              ? (isCompletedToday ? AppColors.success : AppColors.primary)
                                              : const Color(0xFFE65100),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          isDueToday
                                              ? (isCompletedToday ? 'أُنجز اليوم' : 'مقرر اليوم')
                                              : 'يوم استراحة',
                                          style: GoogleFonts.rubik(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.bold,
                                            color: isDueToday
                                                ? (isCompletedToday ? AppColors.success : AppColors.primary)
                                                : const Color(0xFFE65100),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Info Tags Row
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _buildTag(
                                    icon: Icons.repeat_rounded,
                                    label: _getFrequencyLabel(wird),
                                    isDark: isDark,
                                  ),
                                  _buildTag(
                                    icon: Icons.access_time_rounded,
                                    label: wird.scheduleType == 'prayer_linked'
                                        ? 'بعد صلاة ${wird.prayerName ?? 'الفجر'}'
                                        : 'الساعة ${wird.fixedTime ?? '08:00'}',
                                    isDark: isDark,
                                  ),
                                  if (wird.preAlarmMinutes > 0)
                                    _buildTag(
                                      icon: Icons.notifications_active_outlined,
                                      label: wird.type == 'sleep'
                                          ? 'قفل المشتتات قبل النوم بـ ${wird.preAlarmMinutes} د'
                                          : 'منبه مسبق بـ ${wird.preAlarmMinutes} د',
                                      isDark: isDark,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),

                              const Divider(height: 1),
                              const SizedBox(height: 10),

                              // Action Buttons Row: Edit + Delete + Open/Options
                              Row(
                                children: [
                                  // Edit Button
                                  OutlinedButton.icon(
                                    onPressed: () => _openEditWird(context, wird),
                                    icon: const Icon(Icons.edit_rounded, size: 15),
                                    label: Text(
                                      'تعديل',
                                      style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                  const SizedBox(width: 6),

                                  // Delete Button with 30s Spiritual Ayah barrier
                                  IconButton(
                                    onPressed: () => _confirmDeleteWird(context, wird),
                                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                                    tooltip: 'حذف الورد',
                                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                    padding: EdgeInsets.zero,
                                    style: IconButton.styleFrom(
                                      backgroundColor: AppColors.error.withValues(alpha: 0.08),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                  const Spacer(),

                                  // Quick Options / Read button
                                  ElevatedButton.icon(
                                    onPressed: () => WirdOptionsSheet.show(context, wird: wird),
                                    icon: const Icon(Icons.touch_app_rounded, size: 15, color: Colors.white),
                                    label: Text(
                                      'خيارات الورد',
                                      style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      visualDensity: VisualDensity.compact,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                      childCount: filteredWirds.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.accent, size: 15),
            const SizedBox(width: 4),
            Text(
              value,
              style: GoogleFonts.rubik(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 11,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildTag({
    required IconData icon,
    required String label,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF20352A) : const Color(0xFFF0F4F2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.rubik(
              fontSize: 11,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
