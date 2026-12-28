import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/ringtone_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_audio_library_card.dart';
import '../../domain/entities/wird_entity.dart';
import '../../domain/services/wird_schedule_validator.dart';
import '../cubit/wird_cubit.dart';
import '../cubit/wird_state.dart';

class AddWirdSheet extends StatefulWidget {
  final String initialType;
  final WirdEntity? existingWird;
  final Function({
    required String title,
    required String type,
    required String scheduleType,
    String? fixedTime,
    String? prayerName,
    int offsetMinutes,
    int preAlarmMinutes,
    String sleepGuardMode,
    int sleepSnoozeMinutes,
    int targetUnits,
    String unitLabel,
    String frequency,
    List<int> selectedDays,
    String durationPlan,
    String? mediaLink,
    int currentPage,
  }) onSave;

  const AddWirdSheet({
    super.key,
    required this.onSave,
    this.initialType = 'quran',
    this.existingWird,
  });

  static void show(BuildContext context, {
    String initialType = 'quran',
    WirdEntity? existingWird,
    required Function({
      required String title,
      required String type,
      required String scheduleType,
      String? fixedTime,
      String? prayerName,
      int offsetMinutes,
      int preAlarmMinutes,
      String sleepGuardMode,
      int sleepSnoozeMinutes,
      int targetUnits,
      String unitLabel,
      String frequency,
      List<int> selectedDays,
      String durationPlan,
      String? mediaLink,
      int currentPage,
    }) onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddWirdSheet(
        initialType: initialType,
        existingWird: existingWird,
        onSave: onSave,
      ),
    );
  }

  @override
  State<AddWirdSheet> createState() => _AddWirdSheetState();
}

class _AddWirdSheetState extends State<AddWirdSheet> {
  final _titleController = TextEditingController();
  final _unitsController = TextEditingController(text: '5');
  final _startPageController = TextEditingController(text: '1');
  final _mediaLinkController = TextEditingController();

  String _selectedType = 'quran';
  String _frequency = 'daily'; // daily, every_other_day, custom_days, weekly
  Set<int> _selectedDays = {0, 1, 2, 3, 4, 5, 6}; // 0: Sun, 1: Mon, ..., 6: Sat
  String _durationPlan = 'lifetime'; // week, month, three_months, lifetime
  String _scheduleType = 'fixed_time';
  String _selectedPrayer = 'الفجر';
  TimeOfDay _selectedTime = const TimeOfDay(hour: 6, minute: 0);
  int _preAlarm = 10;
  String _sleepGuardMode = 'auto_block'; // auto_block, notify_then_block
  int _sleepSnoozeMinutes = 10; // 5..30
  bool _blockSocialMedia = false;
  bool _blockBeforeStart = false;
  String _alertRingMode = 'app_sound'; // ring_loud, app_sound, silent
  String _alertSoundRaw = 'tone_gentle';
  bool _ringOnSilent = false;
  bool _boostVolume = false;
  String? _customSoundPath;
  String? _customSoundName;
  bool _isPreviewPlaying = false;
  Map<String, String>? _prayerTimesMap;

  final List<Map<String, dynamic>> _types = [
    {'type': 'quran', 'label': 'ورد قرآن', 'icon': Icons.menu_book_rounded, 'color': AppColors.primary},
    {'type': 'custom', 'label': 'ورد خاص باسمك', 'icon': Icons.edit_note_rounded, 'color': const Color(0xFF0D9488)},
    {'type': 'sleep', 'label': 'ورد النوم', 'icon': Icons.bedtime_rounded, 'color': const Color(0xFF3F51B5)},
    {'type': 'youtube', 'label': 'يوتيوب', 'icon': Icons.play_circle_fill_rounded, 'color': const Color(0xFFE53935)},
    {'type': 'reading', 'label': 'قراءة كتب', 'icon': Icons.auto_stories_rounded, 'color': const Color(0xFF1E88E5)},
    {'type': 'hadith', 'label': 'ورد حديث', 'icon': Icons.format_quote_rounded, 'color': const Color(0xFF8E24AA)},
  ];

  // Days of week list
  final List<Map<String, dynamic>> _weekDays = const [
    {'index': 6, 'name': 'السبت', 'short': 'سبت'},
    {'index': 0, 'name': 'الأحد', 'short': 'أحد'},
    {'index': 1, 'name': 'الاثنين', 'short': 'اتنين'},
    {'index': 2, 'name': 'الثلاثاء', 'short': 'تلات'},
    {'index': 3, 'name': 'الأربعاء', 'short': 'أربع'},
    {'index': 4, 'name': 'الخميس', 'short': 'خميس'},
    {'index': 5, 'name': 'الجمعة', 'short': 'جمعة'},
  ];

  @override
  void dispose() {
    RingtoneService.instance.stopPreview();
    _titleController.dispose();
    _unitsController.dispose();
    _startPageController.dispose();
    _mediaLinkController.dispose();
    super.dispose();
  }

  static const List<int> _sleepPreAlarmOptions = [0, 15, 30, 60];
  static const List<int> _standardPreAlarmOptions = [0, 5, 10, 15, 30];
  static const List<String> _validPrayerNames = [
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
    'قيام الليل',
  ];

  int _normalizePreAlarm(int value, String type) {
    final options = type == 'sleep' ? _sleepPreAlarmOptions : _standardPreAlarmOptions;
    if (options.contains(value)) return value;
    // Choose nearest allowed option
    return options.reduce((a, b) => (a - value).abs() <= (b - value).abs() ? a : b);
  }

  String _normalizePrayerName(String? raw) {
    if (raw == null || raw.isEmpty) return 'الفجر';
    if (_validPrayerNames.contains(raw)) return raw;
    switch (raw.toLowerCase().trim()) {
      case 'fajr':
        return 'الفجر';
      case 'dhuhr':
        return 'الظهر';
      case 'asr':
        return 'العصر';
      case 'maghrib':
        return 'المغرب';
      case 'isha':
        return 'العشاء';
      case 'tahajjud':
      case 'qiyam':
        return 'قيام الليل';
      default:
        return 'الفجر';
    }
  }

  void _onTypeChanged(String type) {
    setState(() {
      _selectedType = type;
      if (type == 'quran') {
        _titleController.text = 'ورد القرآن الكريم';
        _unitsController.text = '5';
        _preAlarm = _normalizePreAlarm(_preAlarm, type);
      } else if (type == 'sleep') {
        _titleController.text = 'ورد النوم والاستيقاظ المبكر';
        _unitsController.text = '7';
        _preAlarm = 30;
        _selectedTime = const TimeOfDay(hour: 22, minute: 0);
        _scheduleType = 'fixed_time';
      } else if (type == 'youtube') {
        _titleController.text = 'مقطع يوتيوب نافع';
        _unitsController.text = '1';
        _preAlarm = _normalizePreAlarm(_preAlarm, type);
      } else if (type == 'reading') {
        _titleController.text = 'قراءة كتاب نافع';
        _unitsController.text = '10';
        _preAlarm = _normalizePreAlarm(_preAlarm, type);
      } else if (type == 'hadith') {
        _titleController.text = 'رياض الصالحين';
        _unitsController.text = '3';
        _preAlarm = _normalizePreAlarm(_preAlarm, type);
      } else {
        _titleController.text = '';
        _unitsController.text = '15';
        _preAlarm = _normalizePreAlarm(_preAlarm, type);
      }
    });
  }

  void _toggleDay(int dayIndex) {
    setState(() {
      _frequency = 'custom_days';
      if (_selectedDays.contains(dayIndex)) {
        if (_selectedDays.length > 1) {
          _selectedDays.remove(dayIndex);
        }
      } else {
        _selectedDays.add(dayIndex);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.existingWird != null) {
      final w = widget.existingWird!;
      _selectedType = w.type;
      _titleController.text = w.title;
      _unitsController.text = w.targetUnits.toString();
      _startPageController.text = w.currentPage.toString();
      _mediaLinkController.text = w.mediaLink ?? '';
      _frequency = w.frequency;
      _selectedDays = w.selectedDays.isNotEmpty ? w.selectedDays.toSet() : {0, 1, 2, 3, 4, 5, 6};
      _durationPlan = w.durationPlan;
      _scheduleType = w.scheduleType;
      _selectedPrayer = _normalizePrayerName(w.prayerName);
      _preAlarm = _normalizePreAlarm(w.preAlarmMinutes, w.type);
      _sleepGuardMode = w.sleepGuardMode;
      _sleepSnoozeMinutes = w.sleepSnoozeMinutes.clamp(5, 30);
      _blockSocialMedia = w.blockSocialMedia;
      _blockBeforeStart = w.blockBeforeMinutes > 0;
      _alertRingMode = w.alertRingMode;
      if (w.alertSoundRaw != null && w.alertSoundRaw!.isNotEmpty) {
        _alertSoundRaw = w.alertSoundRaw!;
      }
      _ringOnSilent = w.ringOnSilent;
      _boostVolume = w.boostVolume;
      _customSoundName = w.customSoundName;
      _loadLocalCustomConfig(w.title);
      if (w.fixedTime != null && w.fixedTime!.contains(':')) {
        final parts = w.fixedTime!.split(':');
        _selectedTime = TimeOfDay(hour: int.tryParse(parts[0]) ?? 6, minute: int.tryParse(parts[1]) ?? 0);
      }
    } else {
      _selectedType = widget.initialType;
      if (_selectedType == 'sleep') {
        _titleController.text = 'ورد النوم والاستيقاظ المبكر';
        _unitsController.text = '7';
        _preAlarm = 30;
        _selectedTime = const TimeOfDay(hour: 22, minute: 0);
      } else if (_selectedType == 'youtube') {
        _titleController.text = 'مقطع يوتيوب نافع';
        _unitsController.text = '1';
      } else if (_selectedType == 'reading') {
        _titleController.text = 'قراءة كتاب نافع';
        _unitsController.text = '10';
      } else if (_selectedType == 'hadith') {
        _titleController.text = 'رياض الصالحين';
        _unitsController.text = '3';
      } else if (_selectedType == 'custom') {
        _titleController.text = 'أذكار وعادة طيبة';
        _unitsController.text = '1';
      } else {
        _titleController.text = 'ورد القرآن الكريم';
        _unitsController.text = '5';
      }
    }
    _loadPrayerTimes();
  }

  Future<void> _loadLocalCustomConfig(String title) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('wird_custom_configs_json');
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final cfg = map[title];
      if (cfg is Map<String, dynamic> && mounted) {
        setState(() {
          _blockSocialMedia = cfg['blockSocialMedia'] as bool? ?? _blockSocialMedia;
          _blockBeforeStart = ((cfg['blockBeforeMinutes'] as int?) ?? 0) > 0;
          _alertRingMode = cfg['alertRingMode'] as String? ?? _alertRingMode;
          _alertSoundRaw = cfg['alertSoundRaw'] as String? ?? _alertSoundRaw;
          _ringOnSilent = cfg['ringOnSilent'] as bool? ?? _ringOnSilent;
          _boostVolume = cfg['boostVolume'] as bool? ?? _boostVolume;
          _customSoundPath = cfg['customSoundPath'] as String? ?? _customSoundPath;
          _customSoundName = cfg['customSoundName'] as String? ?? _customSoundName;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPrayerTimes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('CACHED_PRAYER_TIMES');
      if (cached != null) {
        final data = jsonDecode(cached) as Map<String, dynamic>;
        final timings = (data['timings'] is Map<String, dynamic>)
            ? data['timings'] as Map<String, dynamic>
            : data;
        String? pick(String lower, String cap) {
          final raw = timings[lower] ?? timings[cap];
          final value = raw?.toString().split(' ').first.trim();
          return (value != null && value.isNotEmpty) ? value : null;
        }

        final fajr = pick('fajr', 'Fajr');
        final dhuhr = pick('dhuhr', 'Dhuhr');
        final asr = pick('asr', 'Asr');
        final maghrib = pick('maghrib', 'Maghrib');
        final isha = pick('isha', 'Isha');

        if ((fajr != null || dhuhr != null || asr != null || maghrib != null || isha != null) && mounted) {
          setState(() {
            _prayerTimesMap = {
              'fajr': fajr ?? '05:00',
              'dhuhr': dhuhr ?? '11:45',
              'asr': asr ?? '14:45',
              'maghrib': maghrib ?? '17:00',
              'isha': isha ?? '18:20',
            };
          });
        }
      }
    } catch (_) {}
  }

  List<WirdEntity> _getExistingWirds(BuildContext context) {
    try {
      final state = context.read<WirdCubit>().state;
      if (state is WirdLoaded) {
        return state.wirds.where((w) => w.id != widget.existingWird?.id).toList();
      }
    } catch (_) {}
    return [];
  }

  String? _validateSchedule(BuildContext context) {
    return WirdScheduleValidator.validate(
      title: _titleController.text,
      type: _selectedType,
      scheduleType: _scheduleType,
      selectedHour: _selectedTime.hour,
      selectedMinute: _selectedTime.minute,
      otherWirds: _getExistingWirds(context),
      prayerTimesMap: _prayerTimesMap,
      preAlarm: _preAlarm,
      selectedDays: _selectedDays.toList(),
    );
  }

  void _showConflictDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Theme.of(ctx).brightness == Brightness.dark ? AppColors.surfaceDark : Colors.white,
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.accent, size: 28),
            const SizedBox(width: 10),
            Text(
              'تنبيه تعارض المواعيد',
              style: GoogleFonts.rubik(fontSize: 16.5, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ],
        ),
        content: Text(
          message,
          style: GoogleFonts.rubik(fontSize: 13.5, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'حسناً، سأعدل الموعد ✏️',
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.white;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
      padding: EdgeInsets.fromLTRB(
        22,
        14,
        22,
        MediaQuery.of(context).viewInsets.bottom + 22,
      ),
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
          const SizedBox(height: 14),

          // Sheet Title
          Text(
            widget.existingWird != null ? 'تعديل بيانات الورد' : 'تخصيص وِرْد جديد',
            style: GoogleFonts.rubik(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. TYPE SELECTOR
                  Text(
                    'نوع الورد',
                    style: GoogleFonts.rubik(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 94,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _types.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final item = _types[index];
                        final isSelected = _selectedType == item['type'];
                        final color = item['color'] as Color;

                        return GestureDetector(
                          onTap: () => _onTypeChanged(item['type'] as String),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 105,
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? color.withValues(alpha: isDark ? 0.35 : 0.15)
                                  : cardBg,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.2),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  item['icon'] as IconData,
                                  color: isSelected ? color : Colors.grey,
                                  size: 26,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['label'] as String,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    height: 1.2,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    color: isSelected ? (isDark ? Colors.white : color) : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. TITLE FIELD
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: 'عنوان الورد',
                      hintText: _selectedType == 'youtube'
                          ? 'مثال: سلسلة فقه السيرة، بودكاست وعي...'
                          : _selectedType == 'custom'
                              ? 'اكتب اسم وردك الخاص (مثال: قيام الليل، صلة الرحم...)'
                              : 'اسم الورد اليومي',
                      fillColor: cardBg,
                      prefixIcon: const Icon(Icons.bookmark_outline_rounded, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3. YOUTUBE LINK (If YouTube Selected)
                  if (_selectedType == 'youtube') ...[
                    TextField(
                      controller: _mediaLinkController,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: 'رابط اليوتيوب (فيديو أو قائمة تشغيل)',
                        hintText: 'https://youtube.com/watch?v=... أو Playlist',
                        fillColor: cardBg,
                        prefixIcon: const Icon(Icons.link_rounded, color: Color(0xFFE53935)),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.content_paste_rounded, color: Color(0xFFE53935)),
                          tooltip: 'لصق الرابط من الحافظة',
                          onPressed: () async {
                            final data = await Clipboard.getData(Clipboard.kTextPlain);
                            if (data?.text != null && data!.text!.trim().isNotEmpty) {
                              setState(() {
                                _mediaLinkController.text = data.text!.trim();
                              });
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تم لصق رابط اليوتيوب بنجاح'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // 4. QUANTITY & START PAGE
                  Row(
                    children: [
                      Expanded(
                        flex: 6,
                        child: TextField(
                          controller: _unitsController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: _selectedType == 'quran'
                                ? 'عدد الصفحات اليومية'
                                : (_selectedType == 'sleep' ? 'ساعات النوم المستهدفة' : 'الكمية اليومية'),
                            fillColor: cardBg,
                            prefixIcon: const Icon(Icons.format_list_numbered_rounded, color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          _selectedType == 'youtube'
                              ? 'فيديو'
                              : (_selectedType == 'quran' || _selectedType == 'reading'
                                  ? 'صفحة'
                                  : (_selectedType == 'sleep' ? 'ساعات نوم' : 'مرة')),
                          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),

                  // Quick Quantity Selector for Quran
                  if (_selectedType == 'quran') ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _buildQuickQuantityChip('1 صفحة', '1'),
                        _buildQuickQuantityChip('2 صفحة', '2'),
                        _buildQuickQuantityChip('5 صفحات', '5'),
                        _buildQuickQuantityChip('10 صفحات', '10'),
                        _buildQuickQuantityChip('20 صفحة (جزء)', '20'),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Starting Page Field for Quran
                    TextField(
                      controller: _startPageController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'ابدأ القراءة من صفحة رقم (1 - 604)',
                        hintText: '1',
                        fillColor: cardBg,
                        prefixIcon: const Icon(Icons.menu_book_rounded, color: AppColors.accent),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  // 5. REPETITION & FREQUENCY
                  Text(
                    'تكرار الورد والأيام',
                    style: GoogleFonts.rubik(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTonalChip(
                        label: 'كل يوم',
                        selected: _frequency == 'daily',
                        onTap: () {
                          setState(() {
                            _frequency = 'daily';
                            _selectedDays = {0, 1, 2, 3, 4, 5, 6};
                          });
                        },
                        cardBg: cardBg,
                      ),
                      _buildTonalChip(
                        label: 'يوم ويوم',
                        selected: _frequency == 'every_other_day',
                        onTap: () {
                          setState(() {
                            _frequency = 'every_other_day';
                            _selectedDays = {0, 2, 4, 6}; // Alternate
                          });
                        },
                        cardBg: cardBg,
                      ),
                      _buildTonalChip(
                        label: 'أيام محددة في الأسبوع',
                        selected: _frequency == 'custom_days',
                        onTap: () {
                          setState(() {
                            _frequency = 'custom_days';
                            if (_selectedDays.length == 7) {
                              _selectedDays = {0, 2, 4}; // Default to 3 days (Sun, Tue, Thu)
                            }
                          });
                        },
                        cardBg: cardBg,
                      ),
                      _buildTonalChip(
                        label: 'أسبوعي (يوم الجمعة)',
                        selected: _frequency == 'weekly',
                        onTap: () {
                          setState(() {
                            _frequency = 'weekly';
                            _selectedDays = {5}; // Friday
                          });
                        },
                        cardBg: cardBg,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // CIRCULAR DAY SELECTOR (Always accessible or emphasized when custom_days selected)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'حدد أيام الأسبوع للورد:',
                              style: GoogleFonts.rubik(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${_selectedDays.length} أيام مختارة',
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: _weekDays.map((d) {
                            final idx = d['index'] as int;
                            final isDaySelected = _selectedDays.contains(idx);
                            final isFri = idx == 5;

                            return Expanded(
                              child: GestureDetector(
                                onTap: () => _toggleDay(idx),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isDaySelected
                                        ? (isFri ? const Color(0xFF2E7D32) : AppColors.primary)
                                        : surfaceColor,
                                    boxShadow: isDaySelected
                                        ? [
                                            BoxShadow(
                                              color: AppColors.primary.withValues(alpha: 0.3),
                                              blurRadius: 5,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                    border: Border.all(
                                      color: isDaySelected
                                          ? Colors.transparent
                                          : Colors.grey.withValues(alpha: 0.25),
                                      width: 1.2,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    d['short'] as String,
                                    style: GoogleFonts.rubik(
                                      fontSize: 10.5,
                                      fontWeight: isDaySelected ? FontWeight.bold : FontWeight.w500,
                                      color: isDaySelected ? Colors.white : Colors.grey,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 6. DURATION PLAN
                  Text(
                    'مدة الالتزام بالورد',
                    style: GoogleFonts.rubik(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildTonalChip(
                        label: 'أسبوع',
                        selected: _durationPlan == 'week',
                        onTap: () => setState(() => _durationPlan = 'week'),
                        cardBg: cardBg,
                      ),
                      _buildTonalChip(
                        label: 'شهر',
                        selected: _durationPlan == 'month',
                        onTap: () => setState(() => _durationPlan = 'month'),
                        cardBg: cardBg,
                      ),
                      _buildTonalChip(
                        label: '3 أشهر',
                        selected: _durationPlan == 'three_months',
                        onTap: () => setState(() => _durationPlan = 'three_months'),
                        cardBg: cardBg,
                      ),
                      _buildTonalChip(
                        label: 'مدى الحياة إن شاء الله',
                        selected: _durationPlan == 'lifetime',
                        onTap: () => setState(() => _durationPlan = 'lifetime'),
                        cardBg: cardBg,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 7. TIMING & PRAYER LINK
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildTonalChip(
                                label: 'وقت محدد',
                                selected: _scheduleType == 'fixed_time',
                                onTap: () => setState(() => _scheduleType = 'fixed_time'),
                                cardBg: surfaceColor,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTonalChip(
                                label: 'بعد الصلاة',
                                selected: _scheduleType == 'prayer_linked',
                                onTap: () => setState(() => _scheduleType = 'prayer_linked'),
                                cardBg: surfaceColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        if (_scheduleType == 'fixed_time')
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.access_time_rounded, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    'الوقت: ${_selectedTime.format(context)}',
                                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              ElevatedButton(
                                onPressed: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: _selectedTime,
                                  );
                                  if (picked != null) setState(() => _selectedTime = picked);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('تغيير الوقت', style: TextStyle(fontSize: 13)),
                              ),
                            ],
                          )
                        else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'ربط الورد بعد صلاة:',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: DropdownButton<String>(
                                  value: _normalizePrayerName(_selectedPrayer),
                                  underline: const SizedBox.shrink(),
                                  items: const [
                                    DropdownMenuItem(value: 'الفجر', child: Text('الفجر')),
                                    DropdownMenuItem(value: 'الظهر', child: Text('الظهر')),
                                    DropdownMenuItem(value: 'العصر', child: Text('العصر')),
                                    DropdownMenuItem(value: 'المغرب', child: Text('المغرب')),
                                    DropdownMenuItem(value: 'العشاء', child: Text('العشاء')),
                                    DropdownMenuItem(value: 'قيام الليل', child: Text('قيام الليل')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) setState(() => _selectedPrayer = val);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'التوقيت الذكي: يترك وقتاً كافياً للصلاة والسنة، ثم ينبهك بالورد فور استخدام الهاتف لمنع التشتت',
                                    style: GoogleFonts.rubik(fontSize: 11.5, height: 1.35),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const Divider(height: 24),

                        // Pre-alarm
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _selectedType == 'sleep'
                                    ? 'بدء الحظر قبل النوم:'
                                    : 'منبه تحضيري قبل الورد:',
                                style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<int>(
                              value: _normalizePreAlarm(_preAlarm, _selectedType),
                              isDense: true,
                              underline: const SizedBox.shrink(),
                              items: _selectedType == 'sleep'
                                  ? const [
                                      DropdownMenuItem(value: 0, child: Text('في الموعد مباشرة')),
                                      DropdownMenuItem(value: 15, child: Text('قبل بـ 15 دقيقة')),
                                      DropdownMenuItem(value: 30, child: Text('قبل بـ 30 دقيقة')),
                                      DropdownMenuItem(value: 60, child: Text('قبل بساعة كاملة')),
                                    ]
                                  : const [
                                      DropdownMenuItem(value: 0, child: Text('بدون منبه مسبق')),
                                      DropdownMenuItem(value: 5, child: Text('5 دقائق')),
                                      DropdownMenuItem(value: 10, child: Text('10 دقائق')),
                                      DropdownMenuItem(value: 15, child: Text('15 دقيقة')),
                                      DropdownMenuItem(value: 30, child: Text('30 دقيقة')),
                                    ],
                              onChanged: (val) {
                                if (val != null) setState(() => _preAlarm = val);
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 8. SOCIAL MEDIA BLOCKER TOGGLE (Specifically for Sleep Wird)
                  if (_selectedType == 'sleep') ...[
                    Material(
                      color: AppColors.accent.withValues(alpha: 0.10),
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: AppColors.accent.withValues(alpha: 0.25)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.shield_moon_rounded, color: AppColors.accent),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'وضع الحماية وقت النوم',
                                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          RadioGroup<String>(
                            groupValue: _sleepGuardMode,
                            onChanged: (v) {
                              if (v != null) setState(() => _sleepGuardMode = v);
                            },
                            child: Column(
                              children: [
                                RadioListTile<String>(
                                  value: 'auto_block',
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  activeColor: AppColors.primary,
                                  title: Text('حظر السوشيال ميديا تلقائياً', style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600)),
                                  subtitle: Text('يُقفل يوتيوب وتيك توك وإنستجرام تلقائياً عند موعد النوم', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
                                ),
                                RadioListTile<String>(
                                  value: 'notify_then_block',
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  activeColor: AppColors.primary,
                                  title: Text('إشعار تفاعلي أولاً (أذكار / إغلاق الهاتف)', style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600)),
                                  subtitle: Text('يظهر إشعار: افتح أذكار النوم أو اضغط إغلاق الهاتف لتفعيل الحظر', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
                                ),
                              ],
                            ),
                          ),
                          if (_sleepGuardMode == 'notify_then_block') ...[
                            const Divider(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'إعادة التذكير عند تجاهل الإشعار:',
                                    style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                DropdownButton<int>(
                                  value: _sleepSnoozeMinutes,
                                  isDense: true,
                                  underline: const SizedBox.shrink(),
                                  items: const [
                                    DropdownMenuItem(value: 5, child: Text('كل 5 دقائق')),
                                    DropdownMenuItem(value: 10, child: Text('كل 10 دقائق')),
                                    DropdownMenuItem(value: 15, child: Text('كل 15 دقيقة')),
                                    DropdownMenuItem(value: 20, child: Text('كل 20 دقيقة')),
                                    DropdownMenuItem(value: 25, child: Text('كل 25 دقيقة')),
                                    DropdownMenuItem(value: 30, child: Text('كل 30 دقيقة')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) setState(() => _sleepSnoozeMinutes = val);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    ),
                    const SizedBox(height: 24),
                  ] else ...[
                    Material(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile.adaptive(
                            value: _blockSocialMedia,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeThumbColor: AppColors.primary,
                            title: Text(
                              'حظر السوشيال ميديا وقت هذا الورد',
                              style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            subtitle: Text(
                              'يمنع تصفح التطبيقات المشتتة أثناء موعد الورد',
                              style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey.shade600),
                            ),
                            onChanged: (v) => setState(() => _blockSocialMedia = v),
                          ),
                          if (_blockSocialMedia && _preAlarm > 0)
                            CheckboxListTile(
                              value: _blockBeforeStart,
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor: AppColors.primary,
                              title: Text(
                                'بدء الحظر قبل الموعد بـ $_preAlarm دقيقة',
                                style: GoogleFonts.rubik(fontSize: 12),
                              ),
                              onChanged: (v) => setState(() => _blockBeforeStart = v ?? false),
                            ),
                          const Divider(height: 16),
                          Text(
                            'طريقة وصوت التنبيه وقت الورد',
                            style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 12.5),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text('رنين ورفع الصوت', style: GoogleFonts.rubik(fontSize: 11.5)),
                                selected: _alertRingMode == 'ring_loud',
                                onSelected: (_) => setState(() => _alertRingMode = 'ring_loud'),
                              ),
                              ChoiceChip(
                                label: Text('نغمة التطبيق', style: GoogleFonts.rubik(fontSize: 11.5)),
                                selected: _alertRingMode == 'app_sound',
                                onSelected: (_) => setState(() => _alertRingMode = 'app_sound'),
                              ),
                              ChoiceChip(
                                label: Text('صامت (اهتزاز)', style: GoogleFonts.rubik(fontSize: 11.5)),
                                selected: _alertRingMode == 'silent',
                                onSelected: (_) => setState(() => _alertRingMode = 'silent'),
                              ),
                            ],
                          ),
                          if (_alertRingMode != 'silent') ...[
                            const SizedBox(height: 6),
                            SwitchListTile.adaptive(
                              value: _ringOnSilent,
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              activeThumbColor: AppColors.primary,
                              title: Text(
                                'الرنين حتى في الوضع الصامت',
                                style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'الافتراضي احترام مستوى صوت الهاتف والوضع الصامت',
                                style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey.shade600),
                              ),
                              onChanged: (v) => setState(() => _ringOnSilent = v),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.music_note_rounded, color: AppColors.primary, size: 18),
                                      const SizedBox(width: 6),
                                      Text(
                                        'صوت تنبيه الورد',
                                        style: GoogleFonts.rubik(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'اضغط لاختيار النغمة أو الآية التي ترن عند موعد الورد',
                                    style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey.shade600),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: AppColors.primary.withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: DropdownButtonHideUnderline(
                                            child: DropdownButton<String>(
                                              value: const {
                                                'tone_gentle',
                                                'tone_serene',
                                                'tone_ping',
                                                'wird_tone_1',
                                                'wird_tone_2',
                                                'wird_tone_3',
                                                'wird_tone_4',
                                                'wird_dosari_sabbih',
                                                'wird_dosari_fazkuruni',
                                                'wird_dosari_tabattal',
                                                'wird_dosari_rabbana',
                                                'wird_dosari_yunus',
                                                'system',
                                              }.contains(_alertSoundRaw)
                                                  ? _alertSoundRaw
                                                  : 'tone_gentle',
                                              isExpanded: true,
                                              icon: const Icon(
                                                Icons.keyboard_arrow_down_rounded,
                                                color: AppColors.primary,
                                              ),
                                              style: GoogleFonts.rubik(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: isDark ? Colors.white : Colors.black87,
                                              ),
                                              items: const [
                                                DropdownMenuItem(value: 'tone_gentle', child: Text('رنة هادئة ناعمة')),
                                                DropdownMenuItem(value: 'tone_serene', child: Text('نغمة الصفاء والسكينة')),
                                                DropdownMenuItem(value: 'tone_ping', child: Text('نقرة تنبيه سريعة')),
                                                DropdownMenuItem(value: 'wird_tone_1', child: Text('نغمة الورد الهادئة 🌸')),
                                                DropdownMenuItem(value: 'wird_tone_2', child: Text('رنّة المنبه الروحية ✨')),
                                                DropdownMenuItem(value: 'wird_tone_3', child: Text('نغمة التذكير النقية 🕊️')),
                                                DropdownMenuItem(value: 'wird_tone_4', child: Text('رنّة السكينة المباركة 🌙')),
                                                DropdownMenuItem(value: 'wird_dosari_sabbih', child: Text('وسبح بحمد ربك قبل طلوع الشمس وقبل غروبها (الدوسري)')),
                                                DropdownMenuItem(value: 'wird_dosari_fazkuruni', child: Text('فاذكروني أذكركم واشكروا لي (الدوسري)')),
                                                DropdownMenuItem(value: 'wird_dosari_tabattal', child: Text('واذكر اسم ربك وتبتل إليه تبتيلا (الدوسري)')),
                                                DropdownMenuItem(value: 'wird_dosari_rabbana', child: Text('ربنا آتنا في الدنيا حسنة (الدوسري)')),
                                                DropdownMenuItem(value: 'wird_dosari_yunus', child: Text('لا إله إلا أنت سبحانك إني كنت من الظالمين (الدوسري)')),
                                                DropdownMenuItem(value: 'system', child: Text('نغمة الجهاز الافتراضية')),
                                              ],
                                              onChanged: (val) {
                                                if (val != null) {
                                                  RingtoneService.instance.stopPreview();
                                                  setState(() {
                                                    _alertSoundRaw = val;
                                                    _customSoundPath = null;
                                                    _customSoundName = null;
                                                    _isPreviewPlaying = false;
                                                  });
                                                }
                                              },
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        tooltip: _isPreviewPlaying ? 'إيقاف' : 'تشغيل المعاينة',
                                        icon: Icon(
                                          _isPreviewPlaying ? Icons.stop_circle_rounded : Icons.play_circle_filled_rounded,
                                          color: AppColors.primary,
                                          size: 32,
                                        ),
                                        onPressed: () async {
                                          if (_isPreviewPlaying) {
                                            await RingtoneService.instance.stopPreview();
                                            if (mounted) setState(() => _isPreviewPlaying = false);
                                            return;
                                          }
                                          final item = RingtoneService.availableRingtones.firstWhere(
                                            (r) => r.rawName == _alertSoundRaw,
                                            orElse: () => RingtoneService.availableRingtones.first,
                                          );
                                          setState(() => _isPreviewPlaying = true);
                                          await RingtoneService.instance.playPreview(
                                            item,
                                            onCompleted: () {
                                              if (mounted) setState(() => _isPreviewPlaying = false);
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            if (_customSoundName != null && _customSoundName!.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.music_note_rounded, size: 16, color: AppColors.primary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'الملف المخصص: $_customSoundName',
                                        style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.w600),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => setState(() {
                                        _customSoundPath = null;
                                        _customSoundName = null;
                                      }),
                                      child: const Icon(Icons.close_rounded, size: 16, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            CustomAudioLibraryCard(
                              category: 'wird',
                              selectedPath: _customSoundPath,
                              onSelected: (item) {
                                setState(() {
                                  _customSoundPath = item.localPath;
                                  _customSoundName = item.name;
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
          ),

          // SUBMIT BUTTON
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () async {
                final title = _titleController.text.trim();
                if (title.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('يرجى كتابة عنوان الورد أولاً')),
                  );
                  return;
                }

                // Check for scheduling conflicts
                final conflictError = _validateSchedule(context);
                if (conflictError != null) {
                  _showConflictDialog(context, conflictError);
                  return;
                }

                final startPage = int.tryParse(_startPageController.text) ?? 1;

                // Persist per-wird blocking & sound preferences BEFORE onSave so WirdCubit syncs them to backend
                try {
                  final prefs = await SharedPreferences.getInstance();
                  final raw = prefs.getString('wird_custom_configs_json') ?? '{}';
                  final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
                  map[title] = {
                    'blockSocialMedia': _selectedType == 'sleep' ? true : _blockSocialMedia,
                    'blockBeforeMinutes': (_blockSocialMedia && _blockBeforeStart) ? _preAlarm : 0,
                    'alertRingMode': _alertRingMode,
                    'alertSoundRaw': _alertSoundRaw,
                    'ringOnSilent': _ringOnSilent,
                    'boostVolume': false,
                    'customSoundPath': _customSoundPath,
                    'customSoundName': _customSoundName,
                  };
                  await prefs.setString('wird_custom_configs_json', jsonEncode(map));
                } catch (_) {}

                if (!context.mounted) return;
                Navigator.pop(context);
                widget.onSave(
                  title: title,
                  type: _selectedType,
                  scheduleType: _scheduleType,
                  fixedTime: '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                  prayerName: _scheduleType == 'prayer_linked' ? _selectedPrayer : null,
                  offsetMinutes: widget.existingWird?.offsetMinutes ?? 0,
                  preAlarmMinutes: _preAlarm,
                  sleepGuardMode: _sleepGuardMode,
                  sleepSnoozeMinutes: _sleepSnoozeMinutes,
                  targetUnits: int.tryParse(_unitsController.text) ?? 1,
                  unitLabel: _selectedType == 'youtube'
                      ? 'فيديو'
                      : (_selectedType == 'quran' || _selectedType == 'reading'
                          ? 'صفحة'
                          : (_selectedType == 'sleep' ? 'ساعات نوم' : 'مرة')),
                  frequency: _frequency,
                  selectedDays: _selectedDays.toList()..sort(),
                  durationPlan: _durationPlan,
                  mediaLink: _mediaLinkController.text.trim().isNotEmpty
                      ? _mediaLinkController.text.trim()
                      : null,
                  currentPage: startPage.clamp(1, 604),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                widget.existingWird != null ? 'حفظ التعديلات المباركة' : 'حفظ وبدء الورد المبارك',
                style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickQuantityChip(String label, String value) {
    final isSelected = _unitsController.text == value;
    return GestureDetector(
      onTap: () => setState(() => _unitsController.text = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : Colors.grey.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? AppColors.primary : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildTonalChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required Color cardBg,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : cardBg,
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 13,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected ? Colors.white : AppColors.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}
