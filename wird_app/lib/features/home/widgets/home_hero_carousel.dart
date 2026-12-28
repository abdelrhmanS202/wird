import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../khatmah/presentation/cubit/khatmah_state.dart';
import '../../khatmah/presentation/widgets/record_progress_sheet.dart';
import '../../prayer_times/presentation/widgets/prayer_times_card.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../wird_manager/presentation/widgets/add_wird_sheet.dart';
import '../../wird_manager/presentation/screens/wird_focus_session_screen.dart';
import '../../wird_manager/presentation/widgets/transit_mode_sheet.dart';

class HomeHeroCarousel extends StatefulWidget {
  final VoidCallback? onOpenPrayerSettings;

  const HomeHeroCarousel({
    super.key,
    this.onOpenPrayerSettings,
  });

  @override
  State<HomeHeroCarousel> createState() => _HomeHeroCarouselState();
}

class _HomeHeroCarouselState extends State<HomeHeroCarousel> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final carouselHeight = screenWidth < 370 ? 276.0 : 268.0;

    return SizedBox(
      height: carouselHeight,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // 1. CAROUSEL PAGES
          PageView(
            controller: _pageController,
            onPageChanged: (idx) => setState(() => _currentPage = idx),
            children: [
              // 1. PRAYER TIMES CARD
              PrayerTimesCard(
                onOpenSettings: widget.onOpenPrayerSettings,
              ),

              // 2. CURRENT ACTIVE WIRD (KHATMAH) CARD
              _buildCurrentWirdCard(context, isDark),

              // 3. QUICK ADD / SCHEDULE WIRD CARD
              _buildAddWirdCard(context, isDark),
            ],
          ),

          // 2. ELEGANT EMBEDDED PAGINATION DOTS INDICATOR
          Positioned(
            bottom: 7,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.6,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (index) {
                  final isSelected = _currentPage == index;
                  return GestureDetector(
                    onTap: () {
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 5,
                      width: isSelected ? 20 : 6,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.accent
                            : Colors.white.withValues(alpha: 0.40),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.accent.withValues(alpha: 0.4),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentWirdCard(BuildContext context, bool isDark) {
    return BlocBuilder<KhatmahCubit, KhatmahState>(
      builder: (context, state) {
        if (state is KhatmahLoaded) {
          final khatmah = state.khatmah;
          final target = khatmah.dailyTargetPages;
          final progress = khatmah.progressPercentage;

          return Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: isDark
                    ? [const Color(0xFF132B20), const Color(0xFF0D1E16)]
                    : [const Color(0xFF083B29), const Color(0xFF0E543B)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'وردك القرآني لليوم',
                          style: GoogleFonts.rubik(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$target صفحات مستهدفة',
                        style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.white70),
                      ),
                    ),
                  ],
                ),

                // Middle: Pages badge & progress bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المطلوب: من صفحة ${khatmah.todayStartPage} إلى ${khatmah.todayEndPage}',
                            style: GoogleFonts.rubik(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                            ),
                          ),
                          Text(
                            '${(progress * 100).toInt()}% منجز',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.white70),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: Colors.white12,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                        ),
                      ),
                    ],
                  ),
                ),

                // Innovative Time Management Shortcuts: Deep Focus, Transit Mode, Rescue Plan
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WirdFocusSessionScreen(
                                targetStartPage: khatmah.todayStartPage,
                                targetEndPage: khatmah.todayEndPage,
                                onCompleted: () {
                                  context.read<KhatmahCubit>().logProgress(
                                        fromPage: khatmah.todayStartPage,
                                        toPage: khatmah.todayEndPage,
                                      );
                                },
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.timer_outlined, color: AppColors.accent, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  'خلوة الورد',
                                  style: GoogleFonts.rubik(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          TransitModeSheet.show(
                            context,
                            startPage: khatmah.todayStartPage,
                            endPage: khatmah.todayEndPage,
                            onCompletedAsListener: () {
                              context.read<KhatmahCubit>().logProgress(
                                    fromPage: khatmah.todayStartPage,
                                    toPage: khatmah.todayEndPage,
                                  );
                            },
                          );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.headphones_rounded, color: AppColors.accent, size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  'سماع وتفسير',
                                  style: GoogleFonts.rubik(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (progress < 1.0) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuranScreen(initialPage: khatmah.todayStartPage),
                            ),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('خطة الإنقاذ: اقرأ صفحة واحدة الآن لتحافظ على سلسلة ثباتك اليوم'),
                              backgroundColor: AppColors.primary,
                              duration: Duration(seconds: 4),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 5),
                          decoration: BoxDecoration(
                            color: AppColors.goldBonus.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              children: [
                                const Icon(Icons.bolt_rounded, color: AppColors.goldBonus, size: 14),
                                const SizedBox(width: 3),
                                Text(
                                  'إنقاذ السلسلة',
                                  style: GoogleFonts.rubik(fontSize: 11, color: AppColors.goldBonus, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                // Bottom Action Buttons
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuranScreen(
                                initialPage: khatmah.todayStartPage,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.auto_stories_rounded, size: 16),
                        label: Text(
                          'اقرأ في المصحف',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          foregroundColor: AppColors.primary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: ElevatedButton(
                        onPressed: () {
                          RecordProgressSheet.show(
                            context,
                            khatmah: khatmah,
                            onConfirm: (from, to) {
                              context.read<KhatmahCubit>().logProgress(
                                    fromPage: from,
                                    toPage: to,
                                  );
                            },
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          side: const BorderSide(color: Colors.white38, width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'تسجيل إنجاز',
                          style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        if (state is KhatmahLoading || state is KhatmahInitial) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF132B20) : const Color(0xFF083B29),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Center(child: CircularProgressIndicator(color: AppColors.accent)),
          );
        }

        final errorMsg = state is KhatmahError
            ? state.message
            : 'لم يتم تحميل بيانات الختمة الحالية بعد';

        return Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: isDark
                  ? [const Color(0xFF132B20), const Color(0xFF0D1E16)]
                  : [const Color(0xFF083B29), const Color(0xFF0E543B)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: AppColors.accent,
                  size: 26,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'وردك القرآني والختمة',
                style: GoogleFonts.rubik(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                errorMsg,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => context.read<KhatmahCubit>().loadCurrentKhatmah(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  'إعادة المحاولة',
                  style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAddWirdCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: isDark
              ? [const Color(0xFF132B20), const Color(0xFF0D1E16)]
              : [const Color(0xFF083B29), const Color(0xFF0E543B)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add_task_rounded, color: AppColors.accent, size: 18),
              ),
              const SizedBox(width: 8),
              Text(
                'تنظيم وتعيين الأوراد اليومية',
                style: GoogleFonts.rubik(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),

          // Message & Islamic Quote
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule_rounded, color: AppColors.accent, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'اربط وردك بالصلوات الخمس (مثل: بعد الفجر أو العصر)، ونحن نذكرك تلقائياً فور فراغك من الصلاة',
                    style: GoogleFonts.rubik(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.85),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Big Add Button
          ElevatedButton.icon(
            onPressed: () {
              AddWirdSheet.show(
                context,
                onSave: ({
                  required String title,
                  required String type,
                  required String scheduleType,
                  String? fixedTime,
                  String? prayerName,
                  int offsetMinutes = 0,
                  int preAlarmMinutes = 10,
                  String sleepGuardMode = 'auto_block',
                  int sleepSnoozeMinutes = 10,
                  int targetUnits = 1,
                  String unitLabel = 'صفحة',
                  String frequency = 'daily',
                  List<int> selectedDays = const [],
                  String durationPlan = 'lifetime',
                  String? mediaLink,
                  int currentPage = 1,
                }) {
                  context.read<WirdCubit>().addNewWird(
                        title: title,
                        type: type,
                        scheduleType: scheduleType,
                        fixedTime: fixedTime,
                        prayerName: prayerName,
                        offsetMinutes: offsetMinutes,
                        preAlarmMinutes: preAlarmMinutes,
                        sleepGuardMode: sleepGuardMode,
                        sleepSnoozeMinutes: sleepSnoozeMinutes,
                        targetUnits: targetUnits,
                        unitLabel: unitLabel,
                        frequency: frequency,
                        selectedDays: selectedDays,
                        durationPlan: durationPlan,
                        mediaLink: mediaLink,
                        currentPage: currentPage,
                      );
                },
              );
            },
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(
              'تعيين ورد جديد الآن +',
              style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}
