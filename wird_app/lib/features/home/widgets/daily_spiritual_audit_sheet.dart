import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/theme/app_colors.dart';

/// Daily 2-Minute Spiritual Audit (محاسبة النفس الليلية)
///
/// A quick, peaceful accountability check to review the day's prayers,
/// wird, dhikr, eye guarding, and witr before sleep.
class DailySpiritualAuditSheet extends StatefulWidget {
  const DailySpiritualAuditSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DailySpiritualAuditSheet(),
    );
  }

  @override
  State<DailySpiritualAuditSheet> createState() => _DailySpiritualAuditSheetState();
}

class _DailySpiritualAuditSheetState extends State<DailySpiritualAuditSheet> {
  static const String _keyPrefix = 'spiritual_audit_';

  final List<_AuditQuestion> _questions = [
    const _AuditQuestion(
      id: 'prayers',
      title: 'الصلوات الخمس في أوقاتها',
      subtitle: 'أداء صلوات الفريضة في موعدها بخشوع وسكينة',
      icon: Icons.access_time_rounded,
    ),
    const _AuditQuestion(
      id: 'wird',
      title: 'إنجاز الورد القرآني لليوم',
      subtitle: 'قراءة أو استماع المقدار اليومي المحدد من كتاب الله',
      icon: Icons.menu_book_rounded,
    ),
    const _AuditQuestion(
      id: 'dhikr',
      title: 'أذكار الصباح والمساء',
      subtitle: 'تحصين النفس والقلب بذكر الله واستحضار عظمته',
      icon: Icons.verified_rounded,
    ),
    const _AuditQuestion(
      id: 'gaze',
      title: 'حفظ البصر واللسان',
      subtitle: 'الابتعاد عن الشبهات والمواقع المحرمة ولغو الحديث',
      icon: Icons.visibility_off_rounded,
    ),
    const _AuditQuestion(
      id: 'witr',
      title: 'ركعة الوتر وذكر النوم',
      subtitle: 'ختام اليوم بركعة وتر واستغفار قبل النوم',
      icon: Icons.nights_stay_rounded,
    ),
  ];

  final Map<String, bool> _answers = {};
  String? _wirdCompletionReason;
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
    for (final q in _questions) {
      _answers[q.id] = prefs.getBool('${_todayDateKey}_${q.id}') ?? false;
    }

    // Auto-complete Quran wird if completed in daily wirds or pledged via physical mushaf
    final isQuranDone = await WirdAuditSyncHelper.isQuranWirdCompletedToday(preferences: prefs);
    if (isQuranDone) {
      _answers['wird'] = true;
      await prefs.setBool('${_todayDateKey}_wird', true);
      _wirdCompletionReason = await WirdAuditSyncHelper.getQuranCompletionReasonToday(preferences: prefs);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }

    // Asynchronously synchronize with Backend
    try {
      if (di.sl.isRegistered<ApiConsumer>()) {
        final api = di.sl<ApiConsumer>();
        api.get('/audit/today').then((res) async {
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
    } catch (_) {}
  }

  Future<void> _toggleQuestion(String id) async {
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

    // Asynchronously synchronize toggle with Backend
    try {
      if (di.sl.isRegistered<ApiConsumer>()) {
        final api = di.sl<ApiConsumer>();
        api.post('/audit/toggle', body: {
          'question_id': id,
          'status': updated,
        }).catchError((_) {
          if (di.sl.isRegistered<OfflineSyncService>()) {
            final now = DateTime.now();
            final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
            di.sl<OfflineSyncService>().enqueueAudit(
              auditDate: todayStr,
              prayersCompleted: id == 'prayers' ? updated : null,
              wirdCompleted: id == 'wird' ? updated : null,
              dhikrCompleted: id == 'dhikr' ? updated : null,
              gazeCompleted: id == 'gaze' ? updated : null,
              witrCompleted: id == 'witr' ? updated : null,
            );
          }
        });
      }
    } catch (_) {}
  }

  int get _scoreCount => _answers.values.where((v) => v).length;
  int get _percentage => (_scoreCount / _questions.length * 100).toInt();

  String get _serenityFeedback {
    if (_scoreCount == 5) {
      return 'سكينة تامة.. تقبل الله طاعتك وثبت قلبك على الهدى';
    } else if (_scoreCount >= 3) {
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
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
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
                const SizedBox(height: 16),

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
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'وقفة صادقة لدقيقة واحدة مع نفسك قبل ختام يومك',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Serenity Score Banner
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(18),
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
                              'معدل سكينة اليوم: $_scoreCount من 5',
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
                const SizedBox(height: 16),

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
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (isAnswered ? AppColors.accent : Colors.grey).withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                q.icon,
                                color: isAnswered ? AppColors.accent : Colors.grey,
                                size: 20,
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
                                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    q.subtitle,
                                    style: GoogleFonts.rubik(
                                      fontSize: 11,
                                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                    ),
                                  ),
                                  if (q.id == 'wird' && isAnswered && _wirdCompletionReason != null) ...[
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.accent.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.check_circle_rounded, size: 13, color: AppColors.accent),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              _wirdCompletionReason!,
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
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                isAnswered ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                color: isAnswered ? AppColors.accent : Colors.grey.shade400,
                                size: 26,
                              ),
                              onPressed: () => _toggleQuestion(q.id),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Close Button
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
