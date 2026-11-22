import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/wird_entity.dart';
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
  bool _enableSocialBlocker = true;
  Map<String, String>? _prayerTimesMap;

  final List<Map<String, dynamic>> _types = [
    {'type': 'quran', 'label': 'ورد قرآن', 'icon': Icons.menu_book_rounded, 'color': AppColors.primary},
    {'type': 'sleep', 'label': 'ورد النوم', 'icon': Icons.bedtime_rounded, 'color': const Color(0xFF3F51B5)},
    {'type': 'youtube', 'label': 'يوتيوب', 'icon': Icons.play_circle_fill_rounded, 'color': const Color(0xFFE53935)},
    {'type': 'reading', 'label': 'قراءة كتب', 'icon': Icons.auto_stories_rounded, 'color': const Color(0xFF1E88E5)},
    {'type': 'hadith', 'label': 'ورد حديث', 'icon': Icons.format_quote_rounded, 'color': const Color(0xFF8E24AA)},
    {'type': 'custom', 'label': 'عادة أو ذكر', 'icon': Icons.check_circle_rounded, 'color': AppColors.accent},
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
    _titleController.dispose();
    _unitsController.dispose();
    _startPageController.dispose();
    _mediaLinkController.dispose();
    super.dispose();
  }

  void _onTypeChanged(String type) {
    setState(() {
      _selectedType = type;
      if (type == 'quran') {
        _titleController.text = 'ورد القرآن الكريم';
        _unitsController.text = '5';
      } else if (type == 'sleep') {
        _titleController.text = 'ورد النوم والاستيقاظ المبكر';
        _unitsController.text = '7';
        _preAlarm = 30;
        _selectedTime = const TimeOfDay(hour: 22, minute: 0);
        _scheduleType = 'fixed_time';
      } else if (type == 'youtube') {
        _titleController.text = 'مقطع يوتيوب نافع';
        _unitsController.text = '1';
      } else if (type == 'reading') {
        _titleController.text = 'قراءة كتاب نافع';
        _unitsController.text = '10';
      } else if (type == 'hadith') {
        _titleController.text = 'رياض الصالحين';
        _unitsController.text = '3';
      } else {
        _titleController.text = 'أذكار وعادة طيبة';
        _unitsController.text = '1';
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
      _selectedPrayer = w.prayerName ?? 'الفجر';
      _preAlarm = w.preAlarmMinutes;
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

  Future<void> _loadPrayerTimes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('CACHED_PRAYER_TIMES');
      if (cached != null) {
        final data = jsonDecode(cached) as Map<String, dynamic>;
        final timings = data['timings'] as Map<String, dynamic>?;
        if (timings != null) {
          setState(() {
            _prayerTimesMap = {
              'fajr': timings['Fajr']?.toString().split(' ').first ?? '05:00',
              'dhuhr': timings['Dhuhr']?.toString().split(' ').first ?? '11:45',
              'asr': timings['Asr']?.toString().split(' ').first ?? '14:45',
              'maghrib': timings['Maghrib']?.toString().split(' ').first ?? '17:00',
              'isha': timings['Isha']?.toString().split(' ').first ?? '18:20',
            };
          });
        }
      }
    } catch (_) {}
  }

  int _toMinutes(TimeOfDay time) => time.hour * 60 + time.minute;
  int _strToMinutes(String timeStr) {
    final parts = timeStr.split(':');
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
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
    final title = _titleController.text.trim();
    final isSleep = (_selectedType == 'sleep' || title.contains('نوم') || title.contains('النوم'));
    final otherWirds = _getExistingWirds(context);

    // Find if user already has an active sleep wird
    WirdEntity? sleepWird;
    for (final w in otherWirds) {
      if (w.type == 'sleep' || w.title.contains('نوم') || w.title.contains('النوم')) {
        sleepWird = w;
        break;
      }
    }

    if (_scheduleType == 'fixed_time') {
      final selectedMinutes = _toMinutes(_selectedTime);
      final hour = _selectedTime.hour;

      // 1. أذكار الصباح والمساء
      if ((title.contains('صباح') || title.contains('الصباح')) && hour >= 12) {
        return 'أذكار الصباح يكون وقتها في أول النهار (من الفجر حتى الضحى قبل أذان الظهر). يرجى اختيار موعد صباحي ☀️';
      }
      if ((title.contains('مساء') || title.contains('المساء')) && (hour < 15 && hour >= 4)) {
        return 'أذكار المساء يبدأ وقتها بعد صلاة العصر وحتى العشاء. يرجى اختيار موعد مسائي 🌙';
      }

      // 2. تعارض أوقات الصلاة (ترك 15 دقيقة على الأقل)
      if (_prayerTimesMap != null) {
        final prayers = {
          'fajr': 'الفجر',
          'dhuhr': 'الظهر',
          'asr': 'العصر',
          'maghrib': 'المغرب',
          'isha': 'العشاء',
        };

        for (final entry in prayers.entries) {
          final timeStr = _prayerTimesMap![entry.key];
          if (timeStr != null) {
            final pMin = _strToMinutes(timeStr);
            if ((selectedMinutes - pMin).abs() < 15) {
              final suggestedMin = (pMin + 15) % 1440;
              final sH = (suggestedMin ~/ 60).toString().padLeft(2, '0');
              final sM = (suggestedMin % 60).toString().padLeft(2, '0');
              return 'يوجد تعارض مع موعد صلاة ${entry.value} (الساعة $timeStr) 🕌\nيجب ترك 15 دقيقة على الأقل بعد الأذان لأداء الصلاة والسنن.\nالموعد المقترح: $sH:$sM أو بعدها.';
            }
          }
        }
      }

      // 3. قواعد ورد النوم
      if (isSleep) {
        // ورد النوم قبل العشاء
        if (_prayerTimesMap != null && _prayerTimesMap!['isha'] != null) {
          final ishaMin = _strToMinutes(_prayerTimesMap!['isha']!);
          if (selectedMinutes < ishaMin) {
            return 'لا يمكن جعل ورد النوم قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲';
          }
        } else if (hour < 19 && hour >= 4) {
          return 'لا يمكن جعل ورد النوم في أوقات النهار قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲';
        }

        // ورد النوم هو الحد الأقصى لليوم: لا يجوز وجود أوراد بعده
        for (final other in otherWirds) {
          if (other.scheduleType == 'fixed_time' && other.fixedTime != null) {
            final otherMin = _strToMinutes(other.fixedTime!);
            if (otherMin > selectedMinutes && otherMin < 1440) {
              return 'يوجد ورد آخر مجدول بعد موعد نومك المحدد («${other.title}» الساعة ${other.fixedTime}) 🌙\nورد النوم هو الحد الأقصى لليوم؛ يرجى تعديل مواعيد أورادك لتكون قبل موعد النوم.';
            }
          }
        }
      } else {
        // إذا كان هناك ورد نوم موجود، لا يجوز إنشاء ورد بعده
        if (sleepWird != null && sleepWird.fixedTime != null) {
          final sleepMin = _strToMinutes(sleepWird.fixedTime!);
          if (selectedMinutes >= sleepMin) {
            return 'لا يمكن إنشاء أو تعديل الورد ليكون بعد موعد ورد النوم المحدد («${sleepWird.title}» الساعة ${sleepWird.fixedTime}) 🛌\nورد النوم هو الحد الأقصى لليوم لتستيقظ لصلاة الفجر بنشاط وبركة.';
          }
        }
      }

      // 4. تعارض المواعيد مع الأوراد الأخرى في نفس الوقت
      for (final other in otherWirds) {
        if (other.scheduleType == 'fixed_time' && other.fixedTime != null) {
          final otherMin = _strToMinutes(other.fixedTime!);
          if ((selectedMinutes - otherMin).abs() < 15) {
            return 'يوجد تعارض في الموعد مع ورد «${other.title}» المجدول في تمام الساعة ${other.fixedTime} ⏰\nيرجى ترك فارق زمني 15 دقيقة على الأقل بين الأوراد لتتمكن من إتمامها.';
          }
        }
      }
    } else if (_scheduleType == 'prayer_linked') {
      if (_preAlarm < 15) {
        // Optional warning
      }
    }

    return null;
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
                    height: 80,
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
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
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
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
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
                                  value: _selectedPrayer,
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
                              value: _preAlarm,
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

                  // 8. SOCIAL MEDIA BLOCKER TOGGLE
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_rounded, color: AppColors.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedType == 'sleep'
                                    ? 'حظر السوشيال ميديا وتطبيقات الفيديو'
                                    : 'حظر السوشيال ميديا أثناء هذا الورد',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              Text(
                                _selectedType == 'sleep'
                                    ? 'قفل يوتيوب، تيك توك، فيسبوك، وإنستجرام لضمان نوم عميق والاستيقاظ لصلاة الفجر'
                                    : 'قفل فيسبوك وإنستجرام وتفعيل شاشة التركيز',
                                style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _enableSocialBlocker,
                          activeThumbColor: AppColors.accent,
                          onChanged: (v) => setState(() => _enableSocialBlocker = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // SUBMIT BUTTON
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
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

                Navigator.pop(context);
                widget.onSave(
                  title: title,
                  type: _selectedType,
                  scheduleType: _scheduleType,
                  fixedTime: '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                  prayerName: _scheduleType == 'prayer_linked' ? _selectedPrayer : null,
                  preAlarmMinutes: _preAlarm,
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
