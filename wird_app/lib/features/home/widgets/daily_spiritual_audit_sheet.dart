import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../wird_manager/data/models/wird_model.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';

/// Daily Comprehensive Spiritual Audit (محاسبة النفس الليلية)
///
/// A mindful, peaceful accountability sanctuary to review the day's:
/// - 5 Daily Prayers (الفجر، الظهر، العصر، المغرب، العشاء)
/// - Daily Wirds & Quran Progress (الأوراد والقرآن)
/// - Dhikr & Smart Sebha Widget Count (المسبحة وتسبيحات اليوم)
/// - Sunnah & Duha Prayers (السنن الرواتب)
/// - Guarding Senses (حفظ البصر واللسان)
/// - Daily Charity & Good Deeds (صدقة وصنائع المعروف)
/// - Kinship & Parents (بر الوالدين وصلة الرحم)
/// - Witr & Tahajjud (صلاة الوتر وقيام الليل)
/// - Clean Heart & Forgiveness (سلامة الصدر والتسامح)
class DailySpiritualAuditSheet extends StatefulWidget {
  const DailySpiritualAuditSheet({super.key});

  static Future<void> show(BuildContext context) {
    WirdCubit? wirdCubit;
    try {
      wirdCubit = context.read<WirdCubit>();
    } catch (_) {}

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        if (wirdCubit != null) {
          return BlocProvider.value(
            value: wirdCubit,
            child: const DailySpiritualAuditSheet(),
          );
        }
        return const DailySpiritualAuditSheet();
      },
    );
  }

  @override
  State<DailySpiritualAuditSheet> createState() => _DailySpiritualAuditSheetState();
}

class _DailySpiritualAuditSheetState extends State<DailySpiritualAuditSheet> {
  static const String _keyPrefix = 'spiritual_audit_';

  // Comprehensive Authentic Muhasabah Questions
  final List<_AuditQuestion> _questions = const [
    _AuditQuestion(
      id: 'prayers',
      title: 'الصلوات الخمس في أوقاتها',
      subtitle: 'أداء صلوات الفريضة في مواقيتها بخشوع وسكينة',
      icon: Icons.access_time_rounded,
    ),
    _AuditQuestion(
      id: 'sunnah',
      title: 'السنن الرواتب وصلاة الضحى',
      subtitle: 'اثنتا عشرة ركعة سنة راتبة تحفظك وتبني لك بيتاً في الجنة',
      icon: Icons.mosque_rounded,
    ),
    _AuditQuestion(
      id: 'wird',
      title: 'إنجاز الأوراد اليومية والقرآن',
      subtitle: 'قراءة أو استماع المقدار اليومي المحدد من كتاب الله وأورادك',
      icon: Icons.menu_book_rounded,
    ),
    _AuditQuestion(
      id: 'dhikr',
      title: 'أذكار الصباح والمساء والتسبيح',
      subtitle: 'تحصين النفس بذكر الله واستحضار عظمته مع تسبيحات المسبحة',
      icon: Icons.verified_rounded,
    ),
    _AuditQuestion(
      id: 'gaze',
      title: 'حفظ البصر واللسان والجوارح',
      subtitle: 'الابتعاد عن الشبهات والمحرمات وكف اللسان عن الغيبة واللغو',
      icon: Icons.visibility_off_rounded,
    ),
    _AuditQuestion(
      id: 'charity',
      title: 'صدقة اليوم وصنائع المعروف',
      subtitle: 'إدخال سرور، إطعام، أو صدقة ولو بشق تمرة أو كلمة طيبة',
      icon: Icons.volunteer_activism_rounded,
    ),
    _AuditQuestion(
      id: 'family',
      title: 'بر الوالدين وصلة الرحم',
      subtitle: 'إحسان، مكالمة هاتفية، دعاء، أو تواصل طيب مع الأهل والأقارب',
      icon: Icons.favorite_rounded,
    ),
    _AuditQuestion(
      id: 'witr',
      title: 'ركعة الوتر وقيام الليل',
      subtitle: 'ختام اليوم بركعة وتر واستغفار في جوف الليل وسجود خاشع',
      icon: Icons.nights_stay_rounded,
    ),
    _AuditQuestion(
      id: 'forgiveness',
      title: 'سلامة الصدر والعفو قبل النوم',
      subtitle: 'العفو والصفح عن كل من أساء إليك لتبيت طاهر القلب سليم الصدر',
      icon: Icons.favorite_border_rounded,
    ),
  ];

  static const List<Map<String, String>> _prayerList = [
    {'id': 'fajr', 'name': 'الفجر'},
    {'id': 'dhuhr', 'name': 'الظهر'},
    {'id': 'asr', 'name': 'العصر'},
    {'id': 'maghrib', 'name': 'المغرب'},
    {'id': 'isha', 'name': 'العشاء'},
  ];

  final Map<String, bool> _answers = {};
  final Map<String, bool> _prayerChecks = {
    'fajr': false,
    'dhuhr': false,
    'asr': false,
    'maghrib': false,
    'isha': false,
  };

  String? _wirdCompletionReason;
  int _tasbeehCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTodayAudit();
  }

  String get _todayDateKey {
    final now = DateTime.now();
    return '$_keyPrefix${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadTodayAudit() async {
    final prefs = await SharedPreferences.getInstance();
    // Reload to ensure background Android Widget clicks (Sebha) are freshly synced
    await prefs.reload();

    for (final q in _questions) {
      _answers[q.id] = prefs.getBool('${_todayDateKey}_${q.id}') ?? false;
    }

    // 1. Load the 5 Individual Prayers status
    for (final p in _prayerList) {
      final pid = p['id']!;
      _prayerChecks[pid] = prefs.getBool('${_todayDateKey}_prayer_$pid') ?? false;
    }
    final completedPrayers = _prayerChecks.values.where((v) => v).length;
    if (completedPrayers == 5) {
      _answers['prayers'] = true;
      await prefs.setBool('${_todayDateKey}_prayers', true);
    } else if (_answers['prayers'] == true && completedPrayers == 0) {
      // Synchronize master check to all 5
      for (final p in _prayerList) {
        final pid = p['id']!;
        _prayerChecks[pid] = true;
        await prefs.setBool('${_todayDateKey}_prayer_$pid', true);
      }
    }

    // 2. Auto-sync daily tasbeeh from Smart Sebha Android Widget (only for today's date)
    final todayStr = WirdAuditSyncHelper.todayDateStr();
    final savedTasbeehDate = prefs.getString('DAILY_TASBEEH_DATE') ?? '';
    final tasbeeh = savedTasbeehDate == todayStr ? (prefs.getInt('DAILY_TASBEEH_COUNT') ?? 0) : 0;
    _tasbeehCount = tasbeeh;
    if (tasbeeh >= 33 && _answers['dhikr'] != true) {
      _answers['dhikr'] = true;
      await prefs.setBool('${_todayDateKey}_dhikr', true);
    }

    // 3. Auto-sync Quran and scheduled daily wirds
    final isQuranDone = await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs);
    if (isQuranDone) {
      _answers['wird'] = true;
      await prefs.setBool('${_todayDateKey}_wird', true);
      _wirdCompletionReason = await WirdAuditSyncHelper.getQuranCompletionReasonToday(preferences: prefs);
    }

    // Check cached wirds from storage (filtered by isActive and isDueToday)
    try {
      final cachedStr = prefs.getString(WirdAuditSyncHelper.cachedWirdsKey);
      if (cachedStr != null) {
        final List<dynamic> list = json.decode(cachedStr);
        int total = 0;
        int completed = 0;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final wird = WirdModel.fromJson(item);
            if (!wird.isActive || !wird.isDueToday) continue;
            total++;
            if (wird.isCompletedToday) {
              completed++;
            }
          }
        }
        if (total > 0 && completed >= total) {
          _answers['wird'] = true;
          await prefs.setBool('${_todayDateKey}_wird', true);
          _wirdCompletionReason = 'تم إنجاز جميع الأوراد اليومية ($completed من $total)';
        } else if (completed > 0 && _wirdCompletionReason == null) {
          _wirdCompletionReason = 'أنجزت $completed من $total أوراد لليوم';
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoading = false);
    }

    // Asynchronously synchronize with Backend (only when authenticated)
    try {
      if (di.sl.isRegistered<ApiConsumer>()) {
        final api = di.sl<ApiConsumer>();
        if (api.hasToken) {
          api.get(ApiEndpoints.auditToday).then((res) async {
            if (res != null && res is Map && res['data'] != null) {
              final data = res['data'] as Map<String, dynamic>;
              for (final q in _questions) {
                final key = '${q.id}_completed';
                if (data.containsKey(key) && data[key] != null) {
                  final val = data[key] == true;
                  if (val != _answers[q.id]) {
                    _answers[q.id] = val;
                    await prefs.setBool('${_todayDateKey}_${q.id}', val);
                  }
                }
              }
              if (mounted) setState(() {});
            }
          }).catchError((_) {});
        }
      }
    } catch (_) {}
  }

  Future<void> _toggleSinglePrayer(String prayerId) async {
    final current = _prayerChecks[prayerId] ?? false;
    final updated = !current;

    setState(() {
      _prayerChecks[prayerId] = updated;
      final allDone = _prayerChecks.values.every((v) => v);
      _answers['prayers'] = allDone;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${_todayDateKey}_prayer_$prayerId', updated);
    final allDone = _prayerChecks.values.every((v) => v);
    await prefs.setBool('${_todayDateKey}_prayers', allDone);

    _syncBackendToggle('prayers', allDone);
  }

  Future<void> _toggleMasterPrayers() async {
    final currentMaster = _answers['prayers'] ?? false;
    final newMaster = !currentMaster;

    setState(() {
      _answers['prayers'] = newMaster;
      for (final key in _prayerChecks.keys) {
        _prayerChecks[key] = newMaster;
      }
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${_todayDateKey}_prayers', newMaster);
    for (final key in _prayerChecks.keys) {
      await prefs.setBool('${_todayDateKey}_prayer_$key', newMaster);
    }

    _syncBackendToggle('prayers', newMaster);
  }

  Future<void> _toggleQuestion(String id) async {
    if (id == 'prayers') {
      await _toggleMasterPrayers();
      return;
    }

    final current = _answers[id] ?? false;
    final updated = !current;
    setState(() => _answers[id] = updated);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${_todayDateKey}_$id', updated);

    if (id == 'wird') {
      if (updated) {
        await WirdAuditSyncHelper.markQuranWirdCompletedToday(source: 'manual_audit', preferences: prefs);
        _wirdCompletionReason = 'تم التأكيد يدوياً في محاسبة النفس';
      } else {
        await WirdAuditSyncHelper.markQuranWirdUncompletedToday(preferences: prefs);
        _wirdCompletionReason = null;
      }
      if (mounted) setState(() {});
    }

    _syncBackendToggle(id, updated);
  }

  void _syncBackendToggle(String questionId, bool updated) {
    try {
      if (di.sl.isRegistered<ApiConsumer>()) {
        final api = di.sl<ApiConsumer>();
        if (!api.hasToken) return;
        api.post(ApiEndpoints.auditToggle, body: {
          'question_id': questionId,
          'status': updated,
        }).catchError((_) {
          if (di.sl.isRegistered<OfflineSyncService>()) {
            final todayStr = WirdAuditSyncHelper.todayDateStr();
            di.sl<OfflineSyncService>().enqueueAudit(
                  auditDate: todayStr,
                  prayersCompleted: questionId == 'prayers' ? updated : null,
                  sunnahCompleted: questionId == 'sunnah' ? updated : null,
                  wirdCompleted: questionId == 'wird' ? updated : null,
                  dhikrCompleted: questionId == 'dhikr' ? updated : null,
                  gazeCompleted: questionId == 'gaze' ? updated : null,
                  charityCompleted: questionId == 'charity' ? updated : null,
                  familyCompleted: questionId == 'family' ? updated : null,
                  witrCompleted: questionId == 'witr' ? updated : null,
                  forgivenessCompleted: questionId == 'forgiveness' ? updated : null,
                );
          }
        });
      }
    } catch (_) {}
  }

  int get _scoreCount => _answers.values.where((v) => v).length;
  int get _percentage => _questions.isEmpty ? 0 : (_scoreCount / _questions.length * 100).toInt();

  String get _serenityFeedback {
    final ratio = _questions.isEmpty ? 0 : _scoreCount / _questions.length;
    if (ratio >= 0.8) {
      return 'سكينة تامة.. تقبل الله طاعتك وثبت قلبك على الهدى';
    } else if (ratio >= 0.5) {
      return 'يوم طيب مبارك.. استمر في الثبات واستدرك ما فاتك غداً';
    } else {
      return 'استغفر الله وجدد العهد والنية.. باب الرحمة مفتوح دائماً';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.scaffoldLight;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top drag bar
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Top Header
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.psychology_rounded, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'محاسبة النفس الليلية',
                            style: GoogleFonts.rubik(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'وقفة صادقة لدقائق معدودة تزن بها يومك قبل ختام ليلتك',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Serenity Score Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '$_percentage%',
                            style: GoogleFonts.rubik(
                              color: AppColors.goldBonus,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'معدل سكينة اليوم: $_scoreCount من ${_questions.length}',
                              style: GoogleFonts.rubik(
                                color: Colors.white,
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _serenityFeedback,
                              style: GoogleFonts.rubik(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Smart Sebha Widget Integration Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF13251D) : const Color(0xFFF0EBE1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.white12 : const Color(0xFFE2D9C8),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.circle_outlined, color: AppColors.primary, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'حصاد المسبحة الذكية:',
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$_tasbeehCount تسبيحة مسجلة اليوم',
                                  style: GoogleFonts.rubik(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            Text(
                              _tasbeehCount > 0
                                  ? 'متصل ومربوط تلقائياً بودجت المسبحة الخارجية على الشاشة الرئيسية'
                                  : 'سبّح من ودجت المسبحة على الشاشة ليتم رصد وتوثيق تسبيحاتك هنا تلقائياً',
                              style: GoogleFonts.rubik(
                                fontSize: 10,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Questions List
                Expanded(
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _questions.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final q = _questions[index];
                      final isAnswered = _answers[q.id] == true;

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: isAnswered
                              ? Border.all(color: AppColors.primary.withValues(alpha: 0.25), width: 1)
                              : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: (isAnswered ? AppColors.accent : Colors.grey)
                                        .withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    q.icon,
                                    color: isAnswered ? AppColors.accent : Colors.grey,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        q.title,
                                        style: GoogleFonts.rubik(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: isDark
                                              ? AppColors.textPrimaryDark
                                              : AppColors.textPrimaryLight,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        q.subtitle,
                                        style: GoogleFonts.rubik(
                                          fontSize: 11,
                                          color: isDark
                                              ? AppColors.textSecondaryDark
                                              : AppColors.textSecondaryLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    isAnswered
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: isAnswered ? AppColors.accent : Colors.grey.shade400,
                                    size: 26,
                                  ),
                                  onPressed: () => _toggleQuestion(q.id),
                                ),
                              ],
                            ),

                            // Special Interactive Section for the 5 Prayers
                            if (q.id == 'prayers') ...[
                              const SizedBox(height: 8),
                              Row(
                                children: _prayerList.map((p) {
                                  final pid = p['id']!;
                                  final pname = p['name']!;
                                  final isDone = _prayerChecks[pid] == true;

                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () => _toggleSinglePrayer(pid),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 200),
                                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        decoration: BoxDecoration(
                                          color: isDone
                                              ? AppColors.primary
                                              : (isDark
                                                  ? Colors.white.withValues(alpha: 0.06)
                                                  : Colors.black.withValues(alpha: 0.04)),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: isDone
                                                ? AppColors.accent
                                                : (isDark ? Colors.white12 : Colors.black12),
                                            width: isDone ? 1.2 : 0.8,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isDone
                                                  ? Icons.check_circle_rounded
                                                  : Icons.radio_button_unchecked_rounded,
                                              size: 13,
                                              color: isDone ? AppColors.accent : Colors.grey,
                                            ),
                                            const SizedBox(height: 2),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                pname,
                                                style: GoogleFonts.rubik(
                                                  fontSize: 10,
                                                  fontWeight:
                                                      isDone ? FontWeight.bold : FontWeight.w500,
                                                  color: isDone
                                                      ? Colors.white
                                                      : (isDark ? Colors.white70 : Colors.black87),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    _prayerChecks.values.where((v) => v).length == 5
                                        ? Icons.verified_rounded
                                        : Icons.info_outline_rounded,
                                    size: 12,
                                    color: _prayerChecks.values.where((v) => v).length == 5
                                        ? AppColors.accent
                                        : Colors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _prayerChecks.values.where((v) => v).length == 5
                                        ? 'اكتملت جميع الصلوات الخمس في أوقاتها الحمد لله'
                                        : 'أديت ${_prayerChecks.values.where((v) => v).length} من 5 صلوات اليوم',
                                    style: GoogleFonts.rubik(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: _prayerChecks.values.where((v) => v).length == 5
                                          ? AppColors.accent
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // Special Reason Tag for Wird (Quran & Daily Wirds)
                            if (q.id == 'wird' && (isAnswered || _wirdCompletionReason != null)) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        size: 13, color: AppColors.accent),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        _wirdCompletionReason ?? 'تم إنجاز الأوراد المقررة لليوم',
                                        style: GoogleFonts.rubik(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.accent,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Special Tag for Dhikr & Sebha Count
                            if (q.id == 'dhikr' && _tasbeehCount > 0) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        size: 13, color: AppColors.primary),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'ذكرت ربك اليوم $_tasbeehCount مرة بالمسبحة (متصل بالودجت)',
                                        style: GoogleFonts.rubik(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Save & Goodnight Button
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      'حفظ ومتابعة إلى النوم بسلام',
                      style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _AuditQuestion {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  const _AuditQuestion({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}
