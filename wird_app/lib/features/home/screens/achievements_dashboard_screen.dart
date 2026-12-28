import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/theme/app_colors.dart';

class AchievementsDashboardScreen extends StatefulWidget {
  const AchievementsDashboardScreen({super.key});

  @override
  State<AchievementsDashboardScreen> createState() => _AchievementsDashboardScreenState();
}

class _AchievementsDashboardScreenState extends State<AchievementsDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _data;

  static const List<Map<String, String>> _motivationalQuotes = [
    {
      'text': '﴿ وَالَّذِينَ جَاهَدُوا فِينَا لَنَهْدِيَنَّهُمْ سُبُلَنَا ۚ وَإِنَّ اللَّهَ لَمَعَ الْمُحْسِنِينَ ﴾',
      'source': 'سورة العنكبوت: 69',
    },
    {
      'text': '« أَحَبُّ الأَعْمَالِ إِلَى اللَّهِ تَعَالَى أَدْوَمُهَا وَإِنْ قَلَّ »',
      'source': 'متفق عليه',
    },
    {
      'text': '﴿ فَاسْتَقِمْ كَمَا أُمِرْتَ وَمَن تَابَ مَعَكَ ﴾',
      'source': 'سورة هود: 112',
    },
    {
      'text': '﴿ إِنَّ الَّذِينَ قَالُوا رَبُّنَا اللَّهُ ثُمَّ اسْتَقَامُوا تَتَنَزَّلُ عَلَيْهِمُ الْمَلَائِكَةُ ﴾',
      'source': 'سورة فصلت: 30',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _isLoading = true);

    final api = di.sl<ApiConsumer>();
    if (api.hasToken) {
      try {
        await di.sl<OfflineSyncService>().syncPendingData();
        final res = await api.get(ApiEndpoints.analyticsDashboard);
        if (res != null && res['status'] == true && res['data'] is Map<String, dynamic>) {
          if (mounted) {
            setState(() {
              _data = Map<String, dynamic>.from(res['data'] as Map);
              _isLoading = false;
            });
          }
          return;
        }
      } catch (_) {}
    }

    // Offline fallback using local SharedPreferences (wirds, tasbih, adhkar, audit, protection events)
    final prefs = di.sl<SharedPreferences>();
    await prefs.reload();
    final now = DateTime.now();
    final todayStr = _dateStr(now);
    final savedDate = prefs.getString('DAILY_TASBEEH_DATE') ?? '';
    final tasbihCount = savedDate == todayStr ? (prefs.getInt('DAILY_TASBEEH_COUNT') ?? 0) : 0;
    final sabahDone = prefs.getBool('morning_adhkar_done_$todayStr') ?? false;
    final masaaDone = prefs.getBool('evening_adhkar_done_$todayStr') ?? false;
    final adhkarPoints = (sabahDone ? 1 : 0) + (masaaDone ? 1 : 0);

    final cachedWirds = _readJsonList(prefs.getString('CACHED_USER_WIRDS'));
    final completedWirds = <Map<String, dynamic>>[];
    final pendingWirds = <Map<String, dynamic>>[];
    int todayPagesRead = 0;
    for (final w in cachedWirds) {
      if (w['is_active'] == false) continue;
      final isDone = w['last_completed_date'] == todayStr || w['is_completed_today'] == true;
      final entry = {'id': w['id'], 'title': w['title'] ?? '', 'type': w['type'] ?? 'custom'};
      if (isDone) {
        completedWirds.add(entry);
        final wType = (w['type'] ?? '').toString().toLowerCase();
        if (wType == 'quran' || wType == 'reading') {
          final fromP = (w['today_completed_from_page'] as num?)?.toInt();
          final toP = (w['today_completed_to_page'] as num?)?.toInt();
          if (fromP != null && toP != null && toP >= fromP) {
            todayPagesRead += (toP - fromP + 1);
          } else {
            todayPagesRead += (w['target_units'] as num?)?.toInt() ?? 1;
          }
        }
      } else {
        pendingWirds.add(entry);
      }
    }
    final wirdsTotal = completedWirds.length + pendingWirds.length;
    final wirdsCompleted = completedWirds.length;
    final wirdsPercent = wirdsTotal > 0 ? ((wirdsCompleted / wirdsTotal) * 100).round().clamp(0, 100) : 0;

    final auditScore = _localAuditScore(prefs, todayStr);
    final localEvents = _readJsonList(prefs.getString('SYNC_QUEUE_PROTECTION_EVENTS'));
    final eventsByDate = <String, List<Map<String, dynamic>>>{};
    for (final ev in localEvents) {
      final d = (ev['event_date'] ?? todayStr).toString();
      eventsByDate.putIfAbsent(d, () => []).add(ev);
    }

    final start = now.subtract(const Duration(days: 29));
    final days30 = <Map<String, dynamic>>[];
    int goalMetDays = 0;
    int partialDays = 0;
    int warningDays = 0;
    int missedDays = 0;
    int totalEvents = 0;

    for (int i = 0; i < 30; i++) {
      final dStr = _dateStr(start.add(Duration(days: i)));
      final dayEvents = eventsByDate[dStr] ?? const [];
      final evCount = dayEvents.length;
      final isToday = dStr == todayStr;
      final dayDone = isToday ? wirdsCompleted : 0;
      final dayTasbih = isToday ? tasbihCount : 0;
      final dayAudit = _localAuditScore(prefs, dStr);

      String status;
      if (evCount > 0) {
        status = 'temptation_warning';
        warningDays++;
      } else if ((wirdsTotal > 0 && dayDone >= wirdsTotal) || (wirdsTotal == 0 && dayTasbih >= 500)) {
        status = 'goal_met';
        goalMetDays++;
      } else if (dayDone > 0 || dayTasbih > 0 || dayAudit > 0) {
        status = 'partial';
        partialDays++;
      } else {
        status = 'missed';
        missedDays++;
      }
      totalEvents += evCount;

      days30.add({
        'date': dStr,
        'status': status,
        'wirds_total': wirdsTotal,
        'wirds_completed': dayDone,
        'completed_wird_titles': isToday ? completedWirds.map((e) => e['title']).toList() : [],
        'missed_wird_titles': isToday ? pendingWirds.map((e) => e['title']).toList() : [],
        'pages_read': isToday ? todayPagesRead : 0,
        'tasbih_count': dayTasbih,
        'tasbih_goal_met': dayTasbih >= 500,
        'audit_score': dayAudit,
        'audit_max_score': 9,
        'protection_events_count': evCount,
        'protection_targets': dayEvents.map((e) => e['target']).where((t) => t != null).toList(),
      });
    }
    final goalPct = ((goalMetDays / 30) * 100).round();

    if (mounted) {
      setState(() {
        _data = {
          'today': {
            'date': todayStr,
            'wirds_total': wirdsTotal,
            'wirds_completed': wirdsCompleted,
            'wirds_percent': wirdsPercent,
            'completed_wirds': completedWirds,
            'pending_wirds': pendingWirds,
            'protection_events_count': (eventsByDate[todayStr] ?? const []).length,
            'pages_read': todayPagesRead,
            'tasbih_count': tasbihCount,
            'tasbih_target': 500,
            'tasbih_milestone_reached': tasbihCount >= 500,
            'audit_score': auditScore,
            'audit_max_score': 9,
            'sabah_adhkar_completed': sabahDone,
            'masaa_adhkar_completed': masaaDone,
            'adhkar_points': adhkarPoints,
          },
          'monthly': {
            'month_label': '${now.year}-${now.month.toString().padLeft(2, '0')}',
            'pages_read': todayPagesRead,
            'pages_last_month': 0,
            'pages_trend': {'direction': todayPagesRead > 0 ? 'up' : 'same', 'delta_percent': todayPagesRead > 0 ? 100 : 0},
            'wirds_completions': wirdsCompleted,
            'wirds_last_month': 0,
            'wirds_trend': {'direction': wirdsCompleted > 0 ? 'up' : 'same', 'delta_percent': wirdsCompleted > 0 ? 100 : 0},
            'tasbih_total': tasbihCount,
            'tasbih_last_month': 0,
            'tasbih_trend': {'direction': 'same', 'delta_percent': 0},
            'active_days': (tasbihCount > 0 || wirdsCompleted > 0) ? 1 : 0,
            'active_days_last_month': 0,
            'active_days_trend': {'direction': 'same', 'delta_percent': 0},
            'days_tasbih_goal_met': tasbihCount >= 500 ? 1 : 0,
          },
          'streak_days': 0,
          'daily_breakdown': [],
          'thirty_day_report': {
            'start_date': _dateStr(start),
            'end_date': todayStr,
            'days': days30,
            'analysis': {
              'total_days': 30,
              'goal_met_days': goalMetDays,
              'partial_days': partialDays,
              'warning_days': warningDays,
              'missed_days': missedDays,
              'total_protection_events': totalEvents,
              'wird_goal_achievement_percent': goalPct,
              'reached_30_day_goal': goalPct >= 80,
              'total_pages_30d': todayPagesRead,
              'total_tasbih_30d': tasbihCount,
            },
          },
        };
        _isLoading = false;
      });
    }
  }

  String _dateStr(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<Map<String, dynamic>> _readJsonList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  int _localAuditScore(SharedPreferences prefs, String dateStr) {
    const keys = [
      'prayers',
      'sunnah',
      'wird',
      'dhikr',
      'gaze',
      'charity',
      'family',
      'witr',
      'forgiveness',
    ];
    int score = 0;
    for (final k in keys) {
      if (prefs.getBool('spiritual_audit_${dateStr}_$k') == true) score++;
    }
    return score;
  }

  int _resolveAuditMaxScore(Map<String, dynamic> map) {
    final explicit = (map['audit_max_score'] as num?)?.toInt();
    if (explicit != null && explicit > 0) return explicit;
    final todayExplicit = (_data?['today'] is Map)
        ? ((_data!['today'] as Map)['audit_max_score'] as num?)?.toInt()
        : null;
    if (todayExplicit != null && todayExplicit > 0) return todayExplicit;
    final score = (map['audit_score'] as num?)?.toInt() ?? 0;
    return score > 5 ? 9 : (map.containsKey('audit_max_score') ? 9 : 5);
  }

  // Semantic Night/Light palette helpers (restrained, high-contrast, no AI neon)
  Color _cardBg(bool isDark) => isDark ? AppColors.surfaceDark : Colors.white;
  Color _subtleBorder(bool isDark) =>
      isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06);
  Color _titleText(bool isDark) =>
      isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
  Color _mutedText(bool isDark) =>
      isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
  Color _emeraldAccent(bool isDark) =>
      isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
  Color _warningAccent(bool isDark) =>
      isDark ? const Color(0xFFFB923C) : const Color(0xFFEA580C);
  Color _partialAccent(bool isDark) =>
      isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = (_data?['today'] as Map<String, dynamic>?) ?? {};
    final monthly = (_data?['monthly'] as Map<String, dynamic>?) ?? {};
    final streak = (_data?['streak_days'] as num?)?.toInt() ?? 0;
    final breakdown = (_data?['daily_breakdown'] as List<dynamic>?) ?? [];
    final thirtyDay = (_data?['thirty_day_report'] as Map<String, dynamic>?) ?? {};

    return Scaffold(
      backgroundColor: isDark ? AppColors.scaffoldDark : AppColors.scaffoldLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          context.tr('dash_title'),
          style: GoogleFonts.rubik(
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: _titleText(isDark),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: _mutedText(isDark)),
            onPressed: _loadDashboard,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: isDark ? AppColors.goldBonus : AppColors.primary))
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              color: isDark ? AppColors.goldBonus : AppColors.primary,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  // 1. Streak & Today's Tasbih Hero
                  _buildTasbihMilestoneBanner(context, today, streak, isDark),
                  const SizedBox(height: 12),

                  // 2. Motivational Quranic Ayah / Hadith
                  _buildMotivationalAyahCard(context, isDark),
                  const SizedBox(height: 22),

                  // 3. Today's Achievements
                  _sectionTitle(context.tr('dash_today_section'), isDark),
                  const SizedBox(height: 10),
                  _buildTodayGrid(context, today, isDark),
                  const SizedBox(height: 12),

                  // 4. Today's Completed vs Pending Wirds Breakdown
                  _buildTodayWirdsBreakdown(context, today, isDark),
                  const SizedBox(height: 24),

                  // 5. 30-Day Visual Chart, Heatmap & Analysis
                  if (thirtyDay.isNotEmpty) ...[
                    _sectionTitle(context.tr('dash_30d_section'), isDark),
                    const SizedBox(height: 10),
                    _buildThirtyDayChart(context, thirtyDay, isDark),
                    const SizedBox(height: 12),
                    _buildThirtyDaySection(context, thirtyDay, isDark),
                    const SizedBox(height: 24),
                  ],

                  // 6. Monthly Progress & Trends
                  _sectionTitle(context.tr('dash_monthly_section'), isDark),
                  const SizedBox(height: 10),
                  _buildMonthlyTrends(context, monthly, isDark),
                  const SizedBox(height: 24),

                  // 7. Monthly Task Completion Log
                  _sectionTitle(context.tr('dash_monthly_report_section'), isDark),
                  const SizedBox(height: 10),
                  _buildMonthlyReport(context, breakdown, isDark),
                ],
              ),
            ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: GoogleFonts.rubik(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: _titleText(isDark),
      ),
    );
  }

  Widget _buildTasbihMilestoneBanner(
    BuildContext context,
    Map<String, dynamic> today,
    int streak,
    bool isDark,
  ) {
    final tasbihCount = (today['tasbih_count'] as num?)?.toInt() ?? 0;
    final tasbihTarget = (today['tasbih_target'] as num?)?.toInt() ?? 500;
    final reached = tasbihCount >= tasbihTarget;
    final progress = tasbihTarget > 0 ? (tasbihCount / tasbihTarget).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF102219) : AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? AppColors.goldBonus.withValues(alpha: reached ? 0.45 : 0.2)
              : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.goldBonus.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  reached ? Icons.workspace_premium_rounded : Icons.local_fire_department_rounded,
                  color: AppColors.goldBonus,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  reached
                      ? '${context.tr('dash_tasbih_done_prefix')} $tasbihCount ${context.tr('dash_tasbih_done_suffix')}'
                      : '${context.tr('dash_tasbih_goal_prefix')} $tasbihCount / $tasbihTarget',
                  style: GoogleFonts.rubik(
                    color: AppColors.textPrimaryDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${context.tr('dash_streak_prefix')} $streak ${context.tr('dash_day_word')}',
                  style: GoogleFonts.rubik(
                    color: AppColors.goldBonus,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.goldBonus),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            reached
                ? context.tr('dash_tasbih_keep_going')
                : '${context.tr('dash_tasbih_rem_prefix')} ${(tasbihTarget - tasbihCount).clamp(0, tasbihTarget)} ${context.tr('dash_tasbih_rem_suffix')}',
            style: GoogleFonts.rubik(
              color: AppColors.textSecondaryDark,
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMotivationalAyahCard(BuildContext context, bool isDark) {
    final quote = _motivationalQuotes[DateTime.now().day % _motivationalQuotes.length];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF111F18) : const Color(0xFFFDF8EE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? AppColors.goldBonus.withValues(alpha: 0.18)
              : AppColors.goldBonus.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppColors.goldBonus, size: 15),
              const SizedBox(width: 6),
              Text(
                context.tr('dash_ayah_card_label'),
                style: GoogleFonts.rubik(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.goldBonus,
                ),
              ),
              const Spacer(),
              Text(
                quote['source']!,
                style: GoogleFonts.rubik(fontSize: 11, color: _mutedText(isDark)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            quote['text']!,
            style: GoogleFonts.amiri(
              fontSize: 16.5,
              fontWeight: FontWeight.bold,
              height: 1.6,
              color: _titleText(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayGrid(BuildContext context, Map<String, dynamic> today, bool isDark) {
    final wirdsDone = (today['wirds_completed'] as num?)?.toInt() ?? 0;
    final wirdsTotal = (today['wirds_total'] as num?)?.toInt() ?? 0;
    final pagesRead = (today['pages_read'] as num?)?.toInt() ?? 0;
    final tasbihCount = (today['tasbih_count'] as num?)?.toInt() ?? 0;
    final auditScore = (today['audit_score'] as num?)?.toInt() ?? 0;
    final auditMax = (today['audit_max_score'] as num?)?.toInt() ?? (auditScore > 5 ? 9 : 5);
    final adhkarPoints = (today['adhkar_points'] as num?)?.toInt() ?? 0;
    final sabahDone = today['sabah_adhkar_completed'] == true;
    final masaaDone = today['masaa_adhkar_completed'] == true;
    final adhkarStatusText = sabahDone && masaaDone
        ? '$adhkarPoints / 2 (${context.tr('dash_done_both')})'
        : sabahDone
            ? '$adhkarPoints / 2 (${context.tr('dash_done_sabah')})'
            : masaaDone
                ? '$adhkarPoints / 2 (${context.tr('dash_done_masaa')})'
                : '$adhkarPoints / 2';

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.62,
      children: [
        _statCard(context.tr('dash_today_wirds'), '$wirdsDone / $wirdsTotal', Icons.task_alt_rounded, isDark),
        _statCard(context.tr('dash_pages_read'), '$pagesRead ${context.tr('page_unit')}', Icons.menu_book_rounded, isDark),
        _statCard(context.tr('dash_today_tasbih'), '$tasbihCount', Icons.fingerprint_rounded, isDark),
        _statCard(context.tr('dash_audit'), '$auditScore / $auditMax', Icons.verified_rounded, isDark),
        _statCard(context.tr('dash_sabah_masaa'), adhkarStatusText, Icons.wb_sunny_outlined, isDark),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _cardBg(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _subtleBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: (isDark ? AppColors.goldBonus : AppColors.primary).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  icon,
                  color: isDark ? AppColors.goldBonus : AppColors.primary,
                  size: 15,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.rubik(fontSize: 11.5, color: _mutedText(isDark)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: GoogleFonts.rubik(
              fontSize: 17.5,
              fontWeight: FontWeight.w600,
              color: _titleText(isDark),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildTodayWirdsBreakdown(BuildContext context, Map<String, dynamic> today, bool isDark) {
    final completed = (today['completed_wirds'] as List<dynamic>?) ?? [];
    final pending = (today['pending_wirds'] as List<dynamic>?) ?? [];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardBg(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _subtleBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('dash_today_breakdown_title'),
            style: GoogleFonts.rubik(
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
              color: _titleText(isDark),
            ),
          ),
          const SizedBox(height: 10),
          if (completed.isEmpty && pending.isEmpty)
            Text(
              context.tr('dash_no_wirds_yet'),
              style: GoogleFonts.rubik(fontSize: 12, color: _mutedText(isDark)),
            )
          else ...[
            if (completed.isNotEmpty) ...[
              Text(
                context.tr('dash_completed_wirds_label'),
                style: GoogleFonts.rubik(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _emeraldAccent(isDark),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: completed.map((w) {
                  final title = (w as Map)['title']?.toString() ?? '';
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _emeraldAccent(isDark).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded, color: _emeraldAccent(isDark), size: 14),
                        const SizedBox(width: 5),
                        Text(
                          title,
                          style: GoogleFonts.rubik(fontSize: 11.5, color: _titleText(isDark)),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              if (pending.isNotEmpty) const SizedBox(height: 10),
            ],
            if (pending.isNotEmpty) ...[
              Text(
                context.tr('dash_pending_wirds_label'),
                style: GoogleFonts.rubik(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: _mutedText(isDark),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: pending.map((w) {
                  final title = (w as Map)['title']?.toString() ?? '';
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.schedule_rounded, color: _mutedText(isDark), size: 14),
                        const SizedBox(width: 5),
                        Text(
                          title,
                          style: GoogleFonts.rubik(fontSize: 11.5, color: _mutedText(isDark)),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildThirtyDayChart(BuildContext context, Map<String, dynamic> thirtyDay, bool isDark) {
    final days = (thirtyDay['days'] as List<dynamic>?) ?? [];
    if (days.isEmpty) return const SizedBox.shrink();

    int maxScore = 1;
    final scores = <int>[];
    for (final raw in days) {
      final d = raw as Map<String, dynamic>;
      final wirdsDone = (d['wirds_completed'] as num?)?.toInt() ?? 0;
      final pages = (d['pages_read'] as num?)?.toInt() ?? 0;
      final score = (wirdsDone * 5) + pages;
      scores.add(score);
      if (score > maxScore) maxScore = score;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardBg(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _subtleBorder(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: isDark ? AppColors.goldBonus : AppColors.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.tr('dash_chart_title'),
                  style: GoogleFonts.rubik(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: _titleText(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            context.tr('dash_chart_sub'),
            style: GoogleFonts.rubik(fontSize: 11, color: _mutedText(isDark)),
          ),
          const SizedBox(height: 14),
          Container(
            height: 108,
            padding: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: _subtleBorder(isDark), width: 1),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(days.length, (i) {
                final day = days[i] as Map<String, dynamic>;
                final status = day['status']?.toString() ?? 'missed';
                final color = _statusColor(status, isDark);
                final ratio = scores[i] > 0 ? (scores[i] / maxScore).clamp(0.18, 1.0) : 0.08;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _showDayDetailsSheet(context, day, isDark),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: FractionallySizedBox(
                        heightFactor: ratio,
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          decoration: BoxDecoration(
                            color: status == 'missed'
                                ? (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08))
                                : color,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status, bool isDark) {
    switch (status) {
      case 'temptation_warning':
        return _warningAccent(isDark); // Orange for search / protection warning days
      case 'goal_met':
        return _emeraldAccent(isDark); // Emerald for goal met
      case 'partial':
        return _partialAccent(isDark); // Blue for partial activity
      default:
        return isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06);
    }
  }

  Widget _buildThirtyDaySection(BuildContext context, Map<String, dynamic> thirtyDay, bool isDark) {
    final days = (thirtyDay['days'] as List<dynamic>?) ?? [];
    final analysis = (thirtyDay['analysis'] as Map<String, dynamic>?) ?? {};

    final goalPercent = (analysis['wird_goal_achievement_percent'] as num?)?.toInt() ?? 0;
    final reachedGoal = analysis['reached_30_day_goal'] == true;
    final goalMetDays = (analysis['goal_met_days'] as num?)?.toInt() ?? 0;
    final warningDays = (analysis['warning_days'] as num?)?.toInt() ?? 0;
    final totalEvents = (analysis['total_protection_events'] as num?)?.toInt() ?? 0;
    final totalPages30d = (analysis['total_pages_30d'] as num?)?.toInt() ?? 0;
    final totalTasbih30d = (analysis['total_tasbih_30d'] as num?)?.toInt() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 30-Day Heatmap Grid
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _cardBg(isDark),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _subtleBorder(isDark)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 7,
                  crossAxisSpacing: 7,
                  childAspectRatio: 1.18,
                ),
                itemCount: days.length,
                itemBuilder: (ctx, index) {
                  final day = days[index] as Map<String, dynamic>;
                  final dateStr = day['date']?.toString() ?? '';
                  final dayNum = dateStr.length >= 10 ? dateStr.substring(8, 10) : '${index + 1}';
                  final status = day['status']?.toString() ?? 'missed';
                  final color = _statusColor(status, isDark);
                  final isMissed = status == 'missed';

                  return GestureDetector(
                    onTap: () => _showDayDetailsSheet(context, day, isDark),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isMissed ? color : color.withValues(alpha: isDark ? 0.22 : 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isMissed ? Colors.transparent : color.withValues(alpha: 0.45),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            dayNum,
                            style: GoogleFonts.rubik(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isMissed ? _mutedText(isDark) : color,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (status == 'temptation_warning') ...[
                            const SizedBox(width: 2),
                            Icon(Icons.warning_amber_rounded, size: 11, color: color),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _legendItem(_emeraldAccent(isDark), context.tr('dash_legend_goal'), isDark),
                  _legendItem(_warningAccent(isDark), context.tr('dash_legend_warning'), isDark),
                  _legendItem(_partialAccent(isDark), context.tr('dash_legend_partial'), isDark),
                  _legendItem(
                    isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15),
                    context.tr('dash_legend_missed'),
                    isDark,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('dash_tap_day_hint'),
                style: GoogleFonts.rubik(fontSize: 11, color: _mutedText(isDark)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 30-Day Data Analysis Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark
                ? (reachedGoal ? const Color(0xFF0F241A) : const Color(0xFF211812))
                : (reachedGoal ? Colors.green.withValues(alpha: 0.06) : Colors.orange.withValues(alpha: 0.06)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: (reachedGoal ? _emeraldAccent(isDark) : _warningAccent(isDark)).withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.analytics_rounded,
                    color: reachedGoal ? _emeraldAccent(isDark) : _warningAccent(isDark),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr('dash_30d_analysis_title'),
                    style: GoogleFonts.rubik(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: _titleText(isDark),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                reachedGoal ? context.tr('dash_goal_reached') : context.tr('dash_goal_not_reached'),
                style: GoogleFonts.rubik(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: reachedGoal ? _emeraldAccent(isDark) : _warningAccent(isDark),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${context.tr('dash_goal_percent_label')} $goalPercent% ($goalMetDays / 30 ${context.tr('dash_day_word')})',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  color: _titleText(isDark),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${context.tr('dash_warning_days_label')} $warningDays  •  ${context.tr('dash_protection_events_label')} $totalEvents',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  color: _warningAccent(isDark),
                  fontWeight: FontWeight.w500,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${context.tr('dash_30d_totals_label')} $totalPages30d ${context.tr('page_unit')}  •  $totalTasbih30d ${context.tr('dash_tasbih_unit')}',
                style: GoogleFonts.rubik(
                  fontSize: 11.5,
                  color: _mutedText(isDark),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendItem(Color color, String label, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 5),
        Text(label, style: GoogleFonts.rubik(fontSize: 11, color: _mutedText(isDark))),
      ],
    );
  }

  void _showDayDetailsSheet(BuildContext context, Map<String, dynamic> day, bool isDark) {
    final date = day['date']?.toString() ?? '';
    final completedTitles = (day['completed_wird_titles'] as List<dynamic>?) ?? [];
    final missedTitles = (day['missed_wird_titles'] as List<dynamic>?) ?? [];
    final targets = (day['protection_targets'] as List<dynamic>?) ?? [];
    final pages = (day['pages_read'] as num?)?.toInt() ?? 0;
    final tasbih = (day['tasbih_count'] as num?)?.toInt() ?? 0;
    final audit = (day['audit_score'] as num?)?.toInt() ?? 0;
    final auditMax = _resolveAuditMaxScore(day);

    showModalBottomSheet(
      context: context,
      backgroundColor: _cardBg(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${context.tr('dash_day_details_title')} $date',
                style: GoogleFonts.rubik(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _titleText(isDark),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${context.tr('dash_pages_short')} $pages  •  ${context.tr('dash_tasbih_unit')}: $tasbih  •  ${context.tr('dash_audit_short')} $audit/$auditMax',
                style: GoogleFonts.rubik(
                  fontSize: 12.5,
                  color: _mutedText(isDark),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              if (targets.isNotEmpty) ...[
                Text(
                  context.tr('dash_search_events_title'),
                  style: GoogleFonts.rubik(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _warningAccent(isDark),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: targets.map((t) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _warningAccent(isDark).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 15, color: _warningAccent(isDark)),
                        const SizedBox(width: 5),
                        Text(t.toString(), style: GoogleFonts.rubik(fontSize: 11.5, color: _titleText(isDark))),
                      ],
                    ),
                  )).toList(),
                ),
                const SizedBox(height: 14),
              ] else ...[
                Text(
                  context.tr('dash_no_search_events'),
                  style: GoogleFonts.rubik(fontSize: 12, color: _emeraldAccent(isDark)),
                ),
                const SizedBox(height: 14),
              ],
              if (completedTitles.isNotEmpty) ...[
                Text(
                  context.tr('dash_completed_wirds_label'),
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _emeraldAccent(isDark),
                  ),
                ),
                const SizedBox(height: 4),
                Text(completedTitles.join(' • '), style: GoogleFonts.rubik(fontSize: 12, color: _titleText(isDark))),
                const SizedBox(height: 10),
              ],
              if (missedTitles.isNotEmpty) ...[
                Text(
                  context.tr('dash_pending_wirds_label'),
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _mutedText(isDark),
                  ),
                ),
                const SizedBox(height: 4),
                Text(missedTitles.join(' • '), style: GoogleFonts.rubik(fontSize: 12, color: _mutedText(isDark))),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyTrends(BuildContext context, Map<String, dynamic> monthly, bool isDark) {
    return Column(
      children: [
        _trendTile(
          context: context,
          title: context.tr('dash_monthly_pages'),
          currentVal: (monthly['pages_read'] as num?)?.toInt() ?? 0,
          previousVal: (monthly['pages_last_month'] as num?)?.toInt() ?? 0,
          currentLabel: '${monthly['pages_read'] ?? 0} ${context.tr('page_unit')}',
          previousLabel: '${context.tr('dash_last_month')} ${monthly['pages_last_month'] ?? 0}',
          trend: monthly['pages_trend'] as Map<String, dynamic>?,
          isDark: isDark,
        ),
        const SizedBox(height: 8),
        _trendTile(
          context: context,
          title: context.tr('dash_monthly_wirds'),
          currentVal: (monthly['wirds_completions'] as num?)?.toInt() ?? 0,
          previousVal: (monthly['wirds_last_month'] as num?)?.toInt() ?? 0,
          currentLabel: '${monthly['wirds_completions'] ?? 0} ${context.tr('dash_completions_unit')}',
          previousLabel: '${context.tr('dash_last_month')} ${monthly['wirds_last_month'] ?? 0}',
          trend: monthly['wirds_trend'] as Map<String, dynamic>?,
          isDark: isDark,
        ),
        const SizedBox(height: 8),
        _trendTile(
          context: context,
          title: context.tr('dash_monthly_tasbih'),
          currentVal: (monthly['tasbih_total'] as num?)?.toInt() ?? 0,
          previousVal: (monthly['tasbih_last_month'] as num?)?.toInt() ?? 0,
          currentLabel: '${monthly['tasbih_total'] ?? 0} ${context.tr('dash_tasbih_unit')}',
          previousLabel: '${context.tr('dash_last_month')} ${monthly['tasbih_last_month'] ?? 0} • 500+: ${monthly['days_tasbih_goal_met'] ?? 0}',
          trend: monthly['tasbih_trend'] as Map<String, dynamic>?,
          isDark: isDark,
        ),
        const SizedBox(height: 8),
        _trendTile(
          context: context,
          title: context.tr('dash_monthly_active'),
          currentVal: (monthly['active_days'] as num?)?.toInt() ?? 0,
          previousVal: (monthly['active_days_last_month'] as num?)?.toInt() ?? 0,
          currentLabel: '${monthly['active_days'] ?? 0} ${context.tr('dash_day_word')}',
          previousLabel: '${context.tr('dash_last_month')} ${monthly['active_days_last_month'] ?? 0}',
          trend: monthly['active_days_trend'] as Map<String, dynamic>?,
          isDark: isDark,
        ),
      ],
    );
  }

  Widget _trendTile({
    required BuildContext context,
    required String title,
    required int currentVal,
    required int previousVal,
    required String currentLabel,
    required String previousLabel,
    required Map<String, dynamic>? trend,
    required bool isDark,
  }) {
    final direction = trend?['direction']?.toString() ?? 'same';
    final delta = (trend?['delta_percent'] as num?)?.toInt() ?? 0;

    final Color badgeColor = direction == 'up'
        ? _emeraldAccent(isDark)
        : (direction == 'down' ? const Color(0xFFF87171) : _mutedText(isDark));
    final IconData badgeIcon = direction == 'up'
        ? Icons.trending_up_rounded
        : (direction == 'down' ? Icons.trending_down_rounded : Icons.trending_flat_rounded);
    final String badgeText = direction == 'up'
        ? '+$delta%'
        : (direction == 'down' ? '$delta%' : context.tr('dash_steady'));

    final maxVal = (currentVal > previousVal ? currentVal : previousVal).clamp(1, 1000000);
    final currentRatio = (currentVal / maxVal).clamp(0.0, 1.0);
    final prevRatio = (previousVal / maxVal).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _cardBg(isDark),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _subtleBorder(isDark)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.rubik(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: _titleText(isDark),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$currentLabel  •  $previousLabel',
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        color: _mutedText(isDark),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 15, color: badgeColor),
                    const SizedBox(width: 4),
                    Text(
                      badgeText,
                      style: GoogleFonts.rubik(
                        color: badgeColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Visual comparison bars (This Month vs Last Month)
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: currentRatio,
              minHeight: 4,
              backgroundColor: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation<Color>(
                direction == 'down' ? const Color(0xFFF87171) : _emeraldAccent(isDark),
              ),
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: prevRatio,
              minHeight: 3,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(
                isDark ? Colors.white.withValues(alpha: 0.22) : Colors.black.withValues(alpha: 0.2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyReport(BuildContext context, List<dynamic> breakdown, bool isDark) {
    if (breakdown.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cardBg(isDark),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _subtleBorder(isDark)),
        ),
        child: Text(
          context.tr('dash_no_monthly_logs'),
          style: GoogleFonts.rubik(fontSize: 12.5, color: _mutedText(isDark)),
        ),
      );
    }

    return Column(
      children: breakdown.map((raw) {
        final item = raw as Map<String, dynamic>;
        final date = item['date']?.toString() ?? '';
        final pages = (item['pages_read'] as num?)?.toInt() ?? 0;
        final wirds = (item['wirds_completed'] as num?)?.toInt() ?? 0;
        final tasbih = (item['tasbih_count'] as num?)?.toInt() ?? 0;
        final goalMet = item['tasbih_goal_met'] == true;
        final audit = (item['audit_score'] as num?)?.toInt() ?? 0;
        final auditMax = _resolveAuditMaxScore(item);

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: _cardBg(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: goalMet ? AppColors.goldBonus.withValues(alpha: 0.35) : _subtleBorder(isDark),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: GoogleFonts.rubik(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _titleText(isDark),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${context.tr('dash_wirds_short')} $wirds  •  ${context.tr('dash_pages_short')} $pages  •  ${context.tr('dash_audit_short')} $audit/$auditMax',
                      style: GoogleFonts.rubik(
                        fontSize: 11.5,
                        color: _mutedText(isDark),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (goalMet ? AppColors.goldBonus : _emeraldAccent(isDark)).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  goalMet ? '$tasbih ${context.tr('dash_tasbih_unit')} ★' : '$tasbih ${context.tr('dash_tasbih_unit')}',
                  style: GoogleFonts.rubik(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: goalMet ? AppColors.goldBonus : _emeraldAccent(isDark),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
