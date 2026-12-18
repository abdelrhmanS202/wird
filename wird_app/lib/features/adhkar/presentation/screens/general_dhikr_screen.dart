import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/network/api_consumer.dart';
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

  static const List<Map<String, dynamic>> _fridayIntervals = [
    {'minutes': 30, 'label': 'كل 30 دقيقة'},
    {'minutes': 60, 'label': 'كل ساعة'},
    {'minutes': 120, 'label': 'كل ساعتين'},
    {'minutes': 180, 'label': 'كل 3 ساعات'},
  ];

  static const List<Map<String, String>> _fridaySounds = [
    {'id': 'yaaimsale', 'label': 'صلِّ على محمد ﷺ'},
    {'id': 'dosari_salawat', 'label': 'آية الصلاة على النبي (ياسر الدوسري)'},
    {'id': 'minshawi_salawat', 'label': 'آية الصلاة على النبي (المنشاوي)'},
    {'id': 'silent', 'label': 'صامت باهتزاز'},
  ];

  static const List<Map<String, String>> _generalQuranSounds = [
    {'id': 'quran_salawat_dosari', 'label': 'آية الصلاة على النبي (ياسر الدوسري)'},
    {'id': 'quran_salawat_minshawi', 'label': 'آية الصلاة على النبي (المنشاوي)'},
    {'id': 'quran_tatmain', 'label': '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾'},
    {'id': 'quran_subata', 'label': '﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾'},
    {'id': 'quran_bismillah', 'label': 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'},
    {'id': 'quran_alhamdulillah', 'label': 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'},
    {'id': 'quran_ikhlas', 'label': 'قُلْ هُوَ اللَّهُ أَحَدٌ'},
    {'id': 'quran_inshirah', 'label': 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ'},
  ];

  static const List<Map<String, String>> _phrases = [
    {'id': 'auto', 'label': 'تنويع تلقائي'},
    {'id': 'subhanallah', 'label': 'سبحان الله وبحمده'},
    {'id': 'istighfar', 'label': 'أستغفر الله العظيم'},
    {'id': 'salawat', 'label': 'الصلاة على النبي ﷺ'},
    {'id': 'tahlil', 'label': 'لا إله إلا الله'},
    {'id': 'hawqala', 'label': 'لا حول ولا قوة إلا بالله'},
  ];

  static const List<Map<String, String>> _quietStartPresets = [
    {'value': '21:00', 'label': '9:00 م'},
    {'value': '22:00', 'label': '10:00 م'},
    {'value': '23:00', 'label': '11:00 م'},
    {'value': '00:00', 'label': '12:00 ص'},
  ];

  TimeOfDay _parseTimeOfDay(String hhMm, {int fallbackHour = 22}) {
    final parts = hhMm.split(':');
    if (parts.length == 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
      }
    }
    return TimeOfDay(hour: fallbackHour, minute: 0);
  }

  String _toHhMm(TimeOfDay tod) =>
      '${tod.hour.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')}';

  String _formatArabicTime(String hhMm) {
    final tod = _parseTimeOfDay(hhMm);
    final isPm = tod.hour >= 12;
    final h12 = tod.hour % 12 == 0 ? 12 : tod.hour % 12;
    final min = tod.minute.toString().padLeft(2, '0');
    return '$h12:$min ${isPm ? 'مساءً' : 'صباحاً'}';
  }

  Future<void> _pickQuietTime({required bool isStart}) async {
    final initial = _parseTimeOfDay(
      isStart ? _config.quietStart : _config.quietEnd,
      fallbackHour: isStart ? 22 : 5,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    final formatted = _toHhMm(picked);
    await _updateAndSchedule(
      isStart
          ? _config.copyWith(quietStart: formatted)
          : _config.copyWith(quietEnd: formatted),
    );
  }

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
    await GeneralDhikrService.instance.save(
      updated,
      apiConsumer: sl.isRegistered<ApiConsumer>() ? sl<ApiConsumer>() : null,
    );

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
                  title: 'تذكير يوم الجمعة (الصلاة على النبي ﷺ)',
                  icon: Icons.mosque_rounded,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'تذكير الصلاة على النبي ﷺ يوم الجمعة',
                        style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'مفعّل افتراضياً • يعمل يوم الجمعة وليلة الجمعة ويتوقف ${_formatArabicTime(_config.quietStart)}',
                        style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                      ),
                      value: _config.fridayEnabled,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.primary,
                      inactiveThumbColor: Colors.grey.shade400,
                      inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                      onChanged: (v) => _updateAndSchedule(_config.copyWith(fridayEnabled: v)),
                    ),
                    if (_config.fridayEnabled) ...[
                      const Divider(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'تضمين ليلة الجمعة (الخميس مساءً)',
                          style: GoogleFonts.rubik(fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'يبدأ التذكير من مغرب الخميس حتى ${_formatArabicTime(_config.quietStart)}',
                          style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                        ),
                        value: _config.fridayIncludeThursdayNight,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.primary,
                        inactiveThumbColor: Colors.grey.shade400,
                        inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                        onChanged: (v) => _updateAndSchedule(
                          _config.copyWith(fridayIncludeThursdayNight: v),
                        ),
                      ),
                      const Divider(height: 12),
                      Text(
                        'تكرار التذكير يوم الجمعة',
                        style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _fridayIntervals.map((item) {
                          final mins = item['minutes'] as int;
                          return _buildPill(
                            label: item['label'] as String,
                            selected: _config.fridayIntervalMinutes == mins,
                            onTap: () => _updateAndSchedule(
                              _config.copyWith(fridayIntervalMinutes: mins),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'صوت تذكير الجمعة',
                        style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _fridaySounds.map((item) {
                          final id = item['id']!;
                          return _buildPill(
                            label: item['label']!,
                            selected: _config.fridaySoundId == id,
                            onTap: () => _updateAndSchedule(
                              _config.copyWith(fridaySoundId: id),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                _buildCard(
                  cardBg: cardBg,
                  title: 'تفعيل التذكير الدوري العام (اختياري)',
                  icon: Icons.favorite_rounded,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'تذكيري بذكر الله دورياً',
                        style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'اختياري • يتأجل تلقائياً عند الأذان ويتوقف ${_formatArabicTime(_config.quietStart)}',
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
                const SizedBox(height: 16),
                _buildCard(
                  cardBg: cardBg,
                  title: 'وقت إيقاف التنبيهات (ساعات النوم)',
                  icon: Icons.bedtime_rounded,
                  children: [
                    Text(
                      'تتوقف التنبيهات الدورية وتنبيهات الجمعة من ${_formatArabicTime(_config.quietStart)} حتى ${_formatArabicTime(_config.quietEnd)}',
                      style: GoogleFonts.rubik(fontSize: 12.5, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'إيقاف التنبيهات بدءاً من:',
                      style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ..._quietStartPresets.map((item) {
                          final val = item['value']!;
                          return _buildPill(
                            label: item['label']!,
                            selected: _config.quietStart == val,
                            onTap: () => _updateAndSchedule(_config.copyWith(quietStart: val)),
                          );
                        }),
                        _buildPill(
                          label: _quietStartPresets.any((p) => p['value'] == _config.quietStart)
                              ? 'وقت مخصص ⏰'
                              : 'مخصص (${_formatArabicTime(_config.quietStart)})',
                          selected: !_quietStartPresets.any((p) => p['value'] == _config.quietStart),
                          onTap: () => _pickQuietTime(isStart: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'استئناف التنبيهات صباحاً:',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        _buildPill(
                          label: _formatArabicTime(_config.quietEnd),
                          selected: true,
                          onTap: () => _pickQuietTime(isStart: false),
                        ),
                      ],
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
                      const SizedBox(height: 12),
                      Text(
                        'آيات وأذكار قرآنية',
                        style: GoogleFonts.rubik(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _generalQuranSounds.map((s) {
                          final id = s['id']!;
                          return _buildPill(
                            label: s['label']!,
                            selected: _config.soundId == id,
                            onTap: () => _updateAndSchedule(
                              _config.copyWith(soundId: id, clearCustomSound: true),
                            ),
                          );
                        }).toList(),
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
