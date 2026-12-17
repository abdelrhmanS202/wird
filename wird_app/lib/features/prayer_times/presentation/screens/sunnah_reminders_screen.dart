import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/sunnah_reminders_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../services/notification_service.dart';
import '../cubit/prayer_times_cubit.dart';
import '../cubit/prayer_times_state.dart';

class SunnahRemindersScreen extends StatefulWidget {
  const SunnahRemindersScreen({super.key});

  @override
  State<SunnahRemindersScreen> createState() => _SunnahRemindersScreenState();
}

class _SunnahRemindersScreenState extends State<SunnahRemindersScreen> {
  SunnahRemindersConfig _config = const SunnahRemindersConfig();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await SunnahRemindersService.instance.load();
    if (mounted) {
      setState(() {
        _config = loaded;
        _loading = false;
      });
    }
  }

  Future<void> _updateAndSchedule(SunnahRemindersConfig updated) async {
    setState(() => _config = updated);
    await SunnahRemindersService.instance.save(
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

    await NotificationService.instance.scheduleSunnahAndTrackingReminders(
      updated,
      fajrTime: fajrTime,
      maghribTime: maghribTime,
    );
  }

  String _formatArabicTime(String hhMm) {
    final parts = hhMm.split(':');
    final h = parts.length == 2 ? (int.tryParse(parts[0]) ?? 21) : 21;
    final m = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final isPm = h >= 12;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} ${isPm ? 'مساءً' : 'صباحاً'}';
  }

  Future<void> _pickEveningTime() async {
    final parts = _config.eveningReminderTime.split(':');
    final initial = TimeOfDay(
      hour: parts.length == 2 ? (int.tryParse(parts[0]) ?? 21) : 21,
      minute: parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _updateAndSchedule(_config.copyWith(eveningReminderTime: formatted));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'تنبيهات السنن والصيام والختمة',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildCard(
                  cardBg: cardBg,
                  title: 'تنبيهات الصيام والسنن الأسبوعية',
                  icon: Icons.nights_stay_rounded,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('صيام الإثنين والخميس', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تذكير مساء الأحد والأربعاء للنية والاستعداد', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.mondayThursdayEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(mondayThursdayEnabled: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('الأيام البيض (١٣، ١٤، ١٥ هـ)', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تذكير ليلة ١٢ هجرياً وبداية الأيام البيض كل شهر', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.whiteDaysEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(whiteDaysEnabled: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('صيام عرفة وعاشوراء', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تنبيه استباقي ليلة يوم عرفة وتاسوعاء وعاشوراء', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.arafahAshuraEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(arafahAshuraEnabled: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('تذكير السحور التلقائي', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تذكير قبل الفجر لأيام الصيام وورد الصيام المضاف', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.suhoorEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(suhoorEnabled: v)),
                    ),
                    if (_config.suhoorEnabled) ...[
                      const SizedBox(height: 8),
                      Text(
                        'وقت السحور قبل أذان الفجر بـ:',
                        style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [30, 45, 60, 90].map((m) {
                          final selected = _config.suhoorMinutesBeforeFajr == m;
                          return _buildPill(
                            label: '$m دقيقة',
                            selected: selected,
                            onTap: () => _updateAndSchedule(
                              _config.copyWith(suhoorMinutesBeforeFajr: m),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                _buildCard(
                  cardBg: cardBg,
                  title: 'نفحات يوم الجمعة',
                  icon: Icons.auto_awesome_rounded,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('تنبيه ليلة الجمعة (مساء الخميس)', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('رسالة "بكرة الجمعة.. أكثروا من الصلاة على النبي ﷺ"', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.fridayEveEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(fridayEveEnabled: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('سورة الكهف وساعة الاستجابة', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تذكير صباح الجمعة بسورة الكهف وقبل المغرب للدعاء', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.kahfFridayEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(kahfFridayEnabled: v)),
                    ),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'وقت التذكير المسائي:',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        _buildPill(
                          label: _formatArabicTime(_config.eveningReminderTime),
                          selected: true,
                          onTap: _pickEveningTime,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildCard(
                  cardBg: cardBg,
                  title: 'متابعة الورد والختمة',
                  icon: Icons.menu_book_rounded,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('تذكير ورد الختمة اليومي', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('ينبّهك إذا لم تُتم صفحات ختمتك اليومية', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.khatmahDailyReminderEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(khatmahDailyReminderEnabled: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('تنبيه تأخر الورد اليومي', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                      subtitle: Text('تذكير متدرج إذا فات موعد الورد ولم يكتمل بعد', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                      value: _config.wirdOverdueReminderEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(wirdOverdueReminderEnabled: v)),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? AppColors.primary
          : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: GoogleFonts.rubik(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard({
    required Color cardBg,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}
