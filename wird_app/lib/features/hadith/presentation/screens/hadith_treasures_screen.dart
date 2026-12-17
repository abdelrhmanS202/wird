import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/hadith_treasures_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../prayer_times/presentation/cubit/prayer_times_cubit.dart';
import '../../../prayer_times/presentation/cubit/prayer_times_state.dart';
import '../../../prayer_times/services/notification_service.dart';
import '../../data/datasources/hadith_treasures_data.dart';

class HadithTreasuresScreen extends StatefulWidget {
  final String? initialHadithId;

  const HadithTreasuresScreen({
    super.key,
    this.initialHadithId,
  });

  @override
  State<HadithTreasuresScreen> createState() => _HadithTreasuresScreenState();
}

class _HadithTreasuresScreenState extends State<HadithTreasuresScreen> {
  HadithTreasuresConfig _config = const HadithTreasuresConfig();
  bool _loading = true;
  String _selectedCategory = 'all';
  final Map<String, int> _tasbihCounts = {};
  final Map<String, GlobalKey> _itemKeys = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await HadithTreasuresService.instance.load();
    if (mounted) {
      setState(() {
        _config = loaded;
        _loading = false;
      });
      if (widget.initialHadithId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final key = _itemKeys[widget.initialHadithId];
          final ctx = key?.currentContext;
          if (ctx != null) {
            Scrollable.ensureVisible(
              ctx,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              alignment: 0.08,
            );
          }
        });
      }
    }
  }

  Future<void> _updateAndSchedule(HadithTreasuresConfig updated) async {
    setState(() => _config = updated);
    await HadithTreasuresService.instance.save(
      updated,
      apiConsumer: sl.isRegistered<ApiConsumer>() ? sl<ApiConsumer>() : null,
    );

    DateTime? fajrTime;
    DateTime? maghribTime;
    if (mounted) {
      final prayerState = context.read<PrayerTimesCubit>().state;
      if (prayerState is PrayerTimesLoaded) {
        fajrTime = prayerState.timings.getPrayerDateTime('fajr');
        maghribTime = prayerState.timings.getPrayerDateTime('maghrib');
      }
    }

    await NotificationService.instance.scheduleHadithTreasuresReminders(
      updated,
      fajrTime: fajrTime,
      maghribTime: maghribTime,
    );
  }

  bool _isSelectedForNotif(String id) {
    if (_config.selectedIds.isEmpty) return true;
    return _config.selectedIds.contains(id);
  }

  Future<void> _toggleHadithSelection(String id) async {
    List<String> current;
    if (_config.selectedIds.isEmpty) {
      current = HadithTreasuresData.items.map((e) => e.id).where((e) => e != id).toList();
    } else {
      current = List<String>.from(_config.selectedIds);
      if (current.contains(id)) {
        current.remove(id);
      } else {
        current.add(id);
      }
    }
    await _updateAndSchedule(_config.copyWith(selectedIds: current));
  }

  String _formatArabicTime(String hhMm) {
    final parts = hhMm.split(':');
    final h = parts.length == 2 ? (int.tryParse(parts[0]) ?? 15) : 15;
    final m = parts.length == 2 ? (int.tryParse(parts[1]) ?? 30) : 30;
    final isPm = h >= 12;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} ${isPm ? 'مساءً' : 'صباحاً'}';
  }

  Future<void> _pickDailyTime() async {
    final parts = _config.dailyTime.split(':');
    final initial = TimeOfDay(
      hour: parts.length == 2 ? (int.tryParse(parts[0]) ?? 15) : 15,
      minute: parts.length == 2 ? (int.tryParse(parts[1]) ?? 30) : 30,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _updateAndSchedule(_config.copyWith(dailyTime: formatted));
  }

  void _openSettingsSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF13241B) : const Color(0xFFFDF7EC),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'إعدادات إشعارات كنوز الحسنات',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('تذكير يومي بحديث حسنات', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('إرسال حديث متنوع يومياً من الأحاديث المختارة', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.dailyEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) async {
                        await _updateAndSchedule(_config.copyWith(dailyEnabled: v));
                        setSheetState(() {});
                      },
                    ),
                    if (_config.dailyEnabled)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('وقت التذكير اليومي:', style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600)),
                          TextButton.icon(
                            onPressed: () async {
                              await _pickDailyTime();
                              setSheetState(() {});
                            },
                            icon: const Icon(Icons.schedule_rounded, size: 18),
                            label: Text(_formatArabicTime(_config.dailyTime), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    const Divider(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('تذكير أذكار قبل الشروق والغروب (١٠٠×)', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تذكير بعد الفجر وقبل المغرب بفضل التسبيح ١٠٠ مرة', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.sunriseSunsetEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) async {
                        await _updateAndSchedule(_config.copyWith(sunriseSunsetEnabled: v));
                        setSheetState(() {});
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;

    final filteredItems = _selectedCategory == 'all'
        ? HadithTreasuresData.items
        : HadithTreasuresData.items
            .where((item) => item.category == _selectedCategory)
            .toList();

    final activeNotifCount = _config.selectedIds.isEmpty
        ? HadithTreasuresData.items.length
        : _config.selectedIds.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'كنوز الحسنات والأجور المضاعفة',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: 'إعدادات الإشعارات',
            onPressed: _openSettingsSheet,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Top Summary & Category Filter Bar
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F1E16) : const Color(0xFFF6EFE2),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.black.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_rounded, size: 16, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'أحاديث صحيحة وحسنة • $activeNotifCount في جدول الإشعارات',
                              style: GoogleFonts.rubik(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white70 : AppColors.primary,
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: _openSettingsSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'ضبط التنبيهات',
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: HadithTreasuresData.categories.entries.map((entry) {
                            final isSelected = _selectedCategory == entry.key;
                            final count = entry.key == 'all'
                                ? HadithTreasuresData.items.length
                                : HadithTreasuresData.items
                                    .where((e) => e.category == entry.key)
                                    .length;
                            return Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Material(
                                color: isSelected
                                    ? AppColors.primary
                                    : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => setState(() => _selectedCategory = entry.key),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    child: Text(
                                      '${entry.value} ($count)',
                                      style: GoogleFonts.rubik(
                                        fontSize: 12,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                        color: isSelected
                                            ? Colors.white
                                            : (isDark ? Colors.white70 : Colors.black87),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),

                // Hadith Cards List
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(18),
                    itemCount: filteredItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = filteredItems[index];
                      final count = _tasbihCounts[item.id] ?? 0;
                      final completed = count >= item.recommendedCount;
                      final inNotif = _isSelectedForNotif(item.id);
                      final progress = (count / item.recommendedCount).clamp(0.0, 1.0);
                      final isHighlighted = widget.initialHadithId == item.id;
                      final itemKey = _itemKeys.putIfAbsent(item.id, () => GlobalKey());

                      return Container(
                        key: itemKey,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isHighlighted
                                ? AppColors.goldBonus
                                : (completed
                                    ? AppColors.success.withValues(alpha: 0.5)
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : const Color(0xFFE8DFCE))),
                            width: isHighlighted ? 1.8 : 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Card Header
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${index + 1}',
                                    style: GoogleFonts.rubik(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item.title,
                                    style: GoogleFonts.rubik(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.goldBonus.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    item.timingLabel,
                                    style: GoogleFonts.rubik(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? AppColors.goldBonus : const Color(0xFF9A6700),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Hadith Text
                            Text(
                              item.hadithText,
                              style: GoogleFonts.amiri(
                                fontSize: 18,
                                height: 1.8,
                                color: isDark ? Colors.white : const Color(0xFF142B1F),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Exact Dhikr Phrase to recite
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.05)
                                    : const Color(0xFFF7F2E7),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.format_quote_rounded, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item.dhikrPhrase,
                                      style: GoogleFonts.amiri(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Reward Summary Highlight
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.goldBonus.withValues(alpha: isDark ? 0.12 : 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.goldBonus.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.auto_awesome_rounded, size: 17, color: AppColors.goldBonus),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'الفضل والأجر: ${item.rewardSummary}',
                                      style: GoogleFonts.rubik(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white : const Color(0xFF5D4000),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.narratorAndSource,
                              style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                            ),
                            const SizedBox(height: 10),

                            // Tasbih Progress Bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 4,
                                backgroundColor: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.06),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  completed ? AppColors.success : AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Bottom Action Controls
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      setState(() {
                                        _tasbihCounts[item.id] = count + 1;
                                      });
                                    },
                                    icon: Icon(
                                      completed ? Icons.check_circle_rounded : Icons.touch_app_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      'تسبيح: $count / ${item.recommendedCount}',
                                      style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: completed ? AppColors.success : AppColors.primary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                  ),
                                ),
                                if (count > 0) ...[
                                  const SizedBox(width: 6),
                                  IconButton(
                                    tooltip: 'تصفير العدّاد',
                                    onPressed: () => setState(() => _tasbihCounts[item.id] = 0),
                                    icon: const Icon(Icons.refresh_rounded, size: 20),
                                  ),
                                ],
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: inNotif ? 'مفعّل في الإشعارات' : 'غير مفعّل في الإشعارات',
                                  onPressed: () => _toggleHadithSelection(item.id),
                                  icon: Icon(
                                    inNotif
                                        ? Icons.notifications_active_rounded
                                        : Icons.notifications_off_outlined,
                                    color: inNotif ? AppColors.goldBonus : Colors.grey,
                                    size: 21,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'نسخ الحديث وفضله',
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: '${item.hadithText}\n\nالفضل: ${item.rewardSummary}\n(${item.narratorAndSource})',
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy_rounded, size: 19),
                                ),
                              ],
                            ),
                          ],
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
