import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/general_dhikr_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_audio_library_card.dart';
import '../../../prayer_times/presentation/cubit/prayer_times_cubit.dart';
import '../../../prayer_times/presentation/cubit/prayer_times_state.dart';
import '../../../prayer_times/services/notification_service.dart';

class GeneralDhikrScreen extends StatefulWidget {
  const GeneralDhikrScreen({super.key});

  @override
  State<GeneralDhikrScreen> createState() => _GeneralDhikrScreenState();
}

class _GeneralDhikrScreenState extends State<GeneralDhikrScreen> {
  GeneralDhikrConfig _config = const GeneralDhikrConfig();
  bool _loading = true;

  static const List<Map<String, dynamic>> _intervals = [
    {'minutes': 15, 'label': 'كل 15 دقيقة'},
    {'minutes': 30, 'label': 'كل 30 دقيقة'},
    {'minutes': 60, 'label': 'كل ساعة'},
    {'minutes': 120, 'label': 'كل ساعتين'},
    {'minutes': 180, 'label': 'كل 3 ساعات'},
    {'minutes': 360, 'label': 'كل 6 ساعات'},
  ];

  static const List<Map<String, String>> _phrases = [
    {'id': 'auto', 'label': 'تنويع تلقائي'},
    {'id': 'subhanallah', 'label': 'سبحان الله وبحمده'},
    {'id': 'istighfar', 'label': 'أستغفر الله العظيم'},
    {'id': 'salawat', 'label': 'الصلاة على النبي ﷺ'},
    {'id': 'tahlil', 'label': 'لا إله إلا الله'},
    {'id': 'hawqala', 'label': 'لا حول ولا قوة إلا بالله'},
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await GeneralDhikrService.instance.load();
    if (mounted) {
      setState(() {
        _config = loaded;
        _loading = false;
      });
    }
  }

  Future<void> _updateAndSchedule(GeneralDhikrConfig updated) async {
    setState(() => _config = updated);
    await GeneralDhikrService.instance.save(updated);

    List<DateTime>? upcomingPrayers;
    if (mounted) {
      final prayerState = context.read<PrayerTimesCubit>().state;
      if (prayerState is PrayerTimesLoaded) {
        upcomingPrayers = [
          prayerState.timings.getPrayerDateTime('fajr'),
          prayerState.timings.getPrayerDateTime('dhuhr'),
          prayerState.timings.getPrayerDateTime('asr'),
          prayerState.timings.getPrayerDateTime('maghrib'),
          prayerState.timings.getPrayerDateTime('isha'),
        ];
      }
    }

    await NotificationService.instance.scheduleGeneralDhikrReminders(
      updated,
      upcomingPrayerTimes: upcomingPrayers,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'التذكير العام بالله (اذكر الله)',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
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
                  title: 'تفعيل التذكير الدوري',
                  icon: Icons.favorite_rounded,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'تذكيري بذكر الله دورياً',
                        style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'يتأجل تلقائياً إذا اقترب موعد الأذان ويتوقف في ساعات النوم',
                        style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                      ),
                      value: _config.enabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      inactiveThumbColor: Colors.grey.shade400,
                      inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(enabled: v)),
                    ),
                  ],
                ),
                if (_config.enabled) ...[
                  const SizedBox(height: 16),
                  _buildCard(
                    cardBg: cardBg,
                    title: 'كل كم دقيقة أذكّرك؟',
                    icon: Icons.schedule_rounded,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _intervals.map((item) {
                          final mins = item['minutes'] as int;
                          return _buildPill(
                            label: item['label'] as String,
                            selected: _config.intervalMinutes == mins,
                            onTap: () => _updateAndSchedule(_config.copyWith(intervalMinutes: mins)),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildCard(
                    cardBg: cardBg,
                    title: 'صيغة الذكر',
                    icon: Icons.auto_awesome_rounded,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _phrases.map((p) {
                          final id = p['id']!;
                          return _buildPill(
                            label: p['label']!,
                            selected: _config.phraseMode == id,
                            onTap: () => _updateAndSchedule(_config.copyWith(phraseMode: id)),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildCard(
                    cardBg: cardBg,
                    title: 'صوت التذكير',
                    icon: Icons.music_note_rounded,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildPill(
                              label: 'نغمة هادئة',
                              selected: _config.soundId == 'soft_chime',
                              onTap: () => _updateAndSchedule(
                                _config.copyWith(soundId: 'soft_chime', clearCustomSound: true),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildPill(
                              label: 'صامت باهتزاز',
                              selected: _config.soundId == 'silent',
                              onTap: () => _updateAndSchedule(
                                _config.copyWith(soundId: 'silent', clearCustomSound: true),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      CustomAudioLibraryCard(
                        category: 'dhikr',
                        selectedPath: _config.soundId == 'custom' ? _config.customSoundPath : null,
                        onSelected: (item) => _updateAndSchedule(
                          _config.copyWith(
                            soundId: 'custom',
                            customSoundPath: item.localPath,
                            customSoundName: item.name,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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
            textAlign: TextAlign.center,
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}
