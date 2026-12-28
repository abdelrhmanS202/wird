import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/url_helper.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../data/datasources/sleep_local_data_source.dart';

class SleepWirdScreen extends StatefulWidget {
  final int? linkedWirdId;

  const SleepWirdScreen({
    super.key,
    this.linkedWirdId,
  });

  static Route route({int? linkedWirdId}) {
    return MaterialPageRoute(
      builder: (_) => SleepWirdScreen(linkedWirdId: linkedWirdId),
    );
  }

  @override
  State<SleepWirdScreen> createState() => _SleepWirdScreenState();
}

class _SleepWirdScreenState extends State<SleepWirdScreen> {
  final SleepLocalDataSource _dataSource = SleepLocalDataSource.instance;

  bool _isLoading = true;
  NightSurah? _nightSurah;
  List<SleepDhikrItem> _adhkar = [];
  final Map<String, int> _counts = {};

  final List<Map<String, dynamic>> _sunan = [
    {'title': 'الوضوء قبل النوم', 'desc': 'كما تتوضأ للصلاة لنيل بركة الطهارة وحفظ الملائكة', 'done': false},
    {'title': 'نفض الفراش ثلاثاً', 'desc': 'سنة النبي ﷺ: «فإن أحدكم لا يدري ما خلفه بعده»', 'done': false},
    {'title': 'النوم على الشق الأيمن', 'desc': 'مع وضع الكف اليمنى تحت الخد الأيمن', 'done': false},
    {'title': 'نية الاستيقاظ لصلاة الفجر', 'desc': 'عقد العزم وضبط المنبه لأداء الفريضة في وقتها', 'done': false},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final surah = await _dataSource.getNightSurah();
    final adhkar = await _dataSource.getSleepAdhkar();

    if (mounted) {
      setState(() {
        _nightSurah = surah;
        _adhkar = adhkar;
        for (final item in adhkar) {
          _counts[item.id] = 0;
        }
        _isLoading = false;
      });
    }
  }

  void _incrementDhikr(String id, int maxCount) {
    final current = _counts[id] ?? 0;
    if (current < maxCount) {
      setState(() {
        _counts[id] = current + 1;
      });
    }
  }

  int get _completedDhikrCount {
    int done = 0;
    for (final item in _adhkar) {
      if ((_counts[item.id] ?? 0) >= item.count) {
        done++;
      }
    }
    return done;
  }

  void _finishSleepWird() {
    if (widget.linkedWirdId != null && mounted) {
      context.read<WirdCubit>().markCompletedToday(widget.linkedWirdId!);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.nightlight_round, color: AppColors.accent, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'نوم هنيء وفي حفظ الله ورعايته! تم إنجاز ورد النوم والسكينة.',
                style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F261E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final totalAdhkar = _adhkar.length;
    final completedAdhkar = _completedDhikrCount;
    final progress = totalAdhkar > 0 ? (completedAdhkar / totalAdhkar) : 0.0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A1713),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0E221C),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Row(
            children: [
              const Icon(Icons.bedtime_rounded, color: Color(0xFFE2C974), size: 22),
              const SizedBox(width: 8),
              Text(
                'ورد النوم والسكينة',
                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tranquil Header Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF133228), Color(0xFF0C201A)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2C974).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.nights_stay_rounded, color: Color(0xFFE2C974), size: 30),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'حِصْنُ المُسْلِمِ قَبْلَ المَنَام',
                                      style: GoogleFonts.rubik(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '«بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي وَبِكَ أَرْفَعُهُ»',
                                      style: GoogleFonts.amiri(
                                        fontSize: 15,
                                        color: const Color(0xFFB5D4C7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.white12,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'إنجاز أذكار النوم:',
                                style: GoogleFonts.rubik(fontSize: 12, color: Colors.white60),
                              ),
                              Text(
                                '$completedAdhkar من $totalAdhkar أذكار مكتملة',
                                style: GoogleFonts.rubik(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Surah Al-Mulk Card
                    if (_nightSurah != null) ...[
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF183B2F), Color(0xFF102820)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2C974).withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE2C974).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'سُورَةُ اللَّيْلِ المُبَارَكَة',
                                    style: GoogleFonts.rubik(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFE2C974),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                const Icon(Icons.star_rounded, color: Color(0xFFE2C974), size: 20),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _nightSurah!.title,
                              style: GoogleFonts.rubik(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _nightSurah!.hadithVirtue,
                              style: GoogleFonts.rubik(
                                fontSize: 13,
                                color: const Color(0xFFCFE1D9),
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  UrlHelper.launchMediaUrl(context, _nightSurah!.audioUrl);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF225241),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: AppColors.accent.withValues(alpha: 0.4)),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                icon: const Icon(Icons.play_circle_fill_rounded, color: AppColors.accent, size: 22),
                                label: Text(
                                  'الاستماع لسورة الملك وتلاوتها (يوتيوب) 🎧',
                                  style: GoogleFonts.rubik(fontSize: 13.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],

                    // Sunan Checklist
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F261E),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.checklist_rounded, color: AppColors.accent, size: 22),
                              const SizedBox(width: 8),
                              Text(
                                'سُنن وآداب قبل النوم',
                                style: GoogleFonts.rubik(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...List.generate(_sunan.length, (idx) {
                            final item = _sunan[idx];
                            final isDone = item['done'] as bool;
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  item['done'] = !isDone;
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      width: 24,
                                      height: 24,
                                      margin: const EdgeInsets.only(top: 2),
                                      decoration: BoxDecoration(
                                        color: isDone ? AppColors.accent : Colors.white10,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isDone ? AppColors.accent : Colors.white30,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isDone
                                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['title'] as String,
                                            style: GoogleFonts.rubik(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: isDone ? Colors.white70 : Colors.white,
                                              decoration: isDone ? TextDecoration.lineThrough : null,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item['desc'] as String,
                                            style: GoogleFonts.rubik(
                                              fontSize: 11.5,
                                              color: Colors.white54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Adhkar Title
                    Row(
                      children: [
                        const Icon(Icons.shield_moon_rounded, color: Color(0xFFE2C974), size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'أذكار النوم المأثورة الصحيحة',
                          style: GoogleFonts.rubik(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Adhkar Cards
                    ..._adhkar.map((dhikr) {
                      final current = _counts[dhikr.id] ?? 0;
                      final isComplete = current >= dhikr.count;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: isComplete
                              ? const Color(0xFF132F25)
                              : const Color(0xFF0F261E),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isComplete
                                ? AppColors.accent.withValues(alpha: 0.6)
                                : Colors.white.withValues(alpha: 0.07),
                            width: isComplete ? 1.5 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    dhikr.title,
                                    style: GoogleFonts.rubik(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFE2C974),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isComplete
                                        ? AppColors.accent.withValues(alpha: 0.25)
                                        : Colors.white10,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    isComplete
                                        ? 'مكتمل ✓'
                                        : '$current / ${dhikr.count} مرة',
                                    style: GoogleFonts.rubik(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: isComplete ? AppColors.accent : Colors.white70,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              dhikr.text,
                              style: GoogleFonts.amiri(
                                fontSize: 17,
                                height: 1.8,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              dhikr.fadl,
                              style: GoogleFonts.rubik(
                                fontSize: 12,
                                color: const Color(0xFF9EBEB0),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dhikr.source,
                              style: GoogleFonts.rubik(
                                fontSize: 10.5,
                                color: Colors.white38,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: isComplete
                                    ? null
                                    : () => _incrementDhikr(dhikr.id, dhikr.count),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isComplete
                                      ? Colors.white12
                                      : const Color(0xFF1B4D3C),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: Icon(
                                  isComplete ? Icons.check : Icons.touch_app_rounded,
                                  color: isComplete ? Colors.white38 : AppColors.accent,
                                  size: 18,
                                ),
                                label: Text(
                                  isComplete ? 'تمت القراءة' : 'تلاوة وحساب (${current + 1}/${dhikr.count})',
                                  style: GoogleFonts.rubik(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: isComplete ? Colors.white38 : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
        bottomSheet: Container(
          color: const Color(0xFF0E221C),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: SafeArea(
            child: SizedBox(
              height: 52,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _finishSleepWird,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 22),
                label: Text(
                  'تأكيد إتمام ورد النوم والسكينة 🌙',
                  style: GoogleFonts.rubik(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
