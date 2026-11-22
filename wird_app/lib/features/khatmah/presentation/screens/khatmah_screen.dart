import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../hifz/domain/entities/hifz_plan_entity.dart';
import '../../../hifz/presentation/cubit/hifz_cubit.dart';
import '../../../hifz/presentation/cubit/hifz_state.dart';
import '../../../hifz/presentation/widgets/create_hifz_plan_sheet.dart';
import '../../../hifz/presentation/widgets/hifz_self_test_sheet.dart';
import '../../../hifz/presentation/widgets/live_quran_recitation_sheet.dart';
import '../../../hifz/presentation/widgets/sheikh_repetition_sheet.dart';
import '../../../hifz/presentation/widgets/today_hifz_target_card.dart';
import '../../../quran/data/datasources/quran_data_source.dart';
import '../../../quran/presentation/screens/quran_screen.dart';
import '../../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../../wird_manager/presentation/cubit/wird_state.dart';
import '../../domain/entities/khatmah_entity.dart';
import '../cubit/khatmah_cubit.dart';
import '../cubit/khatmah_state.dart';
import '../widgets/bonus_celebration_dialog.dart';
import '../widgets/create_khatmah_sheet.dart';
import '../widgets/khatmah_progress_card.dart';
import '../widgets/record_progress_sheet.dart';
import '../widgets/today_target_card.dart';

class KhatmahScreen extends StatefulWidget {
  const KhatmahScreen({super.key});

  @override
  State<KhatmahScreen> createState() => _KhatmahScreenState();
}

class _KhatmahScreenState extends State<KhatmahScreen> {
  // 0: الختمة والتلاوة, 1: الحفظ والمراجعة
  int _selectedTrack = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              AssetConstants.logo,
              height: 32,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.menu_book_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _selectedTrack == 0
                  ? 'الختمة القرآنية المباركة'
                  : 'تحفيظ القرآن الكريم',
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: _selectedTrack == 0 ? 'تحديث الختمة' : 'تحديث الحفظ',
            onPressed: () {
              if (_selectedTrack == 0) {
                context.read<KhatmahCubit>().loadCurrentKhatmah();
              } else {
                context.read<HifzCubit>().loadCurrentPlan();
              }
            },
          ),
        ],
      ),
      body: _selectedTrack == 0
          ? _buildKhatmahContent(context, isDark)
          : _buildHifzContent(context, isDark),
    );
  }

  /// Dual Top Switcher: [ ختمة وتلاوة ] | [ تحفيظ ومراجعة ]
  Widget _buildTrackSwitcher(bool isDark) {
    final containerBg =
        isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Tab 0: ختمة وتلاوة
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedTrack = 0),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedTrack == 0
                      ? AppColors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: _selectedTrack == 0
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.auto_stories_rounded,
                      size: 18,
                      color: _selectedTrack == 0
                          ? Colors.white
                          : (isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'الختمة والتلاوة',
                      style: GoogleFonts.rubik(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: _selectedTrack == 0
                            ? Colors.white
                            : (isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Tab 1: الحفظ والمراجعة
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedTrack = 1),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedTrack == 1
                      ? AppColors.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: _selectedTrack == 1
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.psychology_rounded,
                      size: 18,
                      color: _selectedTrack == 1
                          ? Colors.white
                          : (isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'الحفظ والمراجعة',
                      style: GoogleFonts.rubik(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: _selectedTrack == 1
                            ? Colors.white
                            : (isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 1. Khatmah & Reading Track View
  Widget _buildKhatmahContent(BuildContext context, bool isDark) {
    return BlocConsumer<KhatmahCubit, KhatmahState>(
      listener: (context, state) {
        if (state is KhatmahLoaded && state.justCelebratedBonus) {
          BonusCelebrationDialog.show(context, state.bonusAmount);
        } else if (state is KhatmahError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message, style: GoogleFonts.rubik()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is KhatmahLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (state is KhatmahLoaded) {
          final activeKhatmah = state.khatmah;
          final allKhatmahs = state.allKhatmahs.isNotEmpty
              ? state.allKhatmahs
              : [activeKhatmah];

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => context.read<KhatmahCubit>().loadCurrentKhatmah(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Dual Switcher at top
                  _buildTrackSwitcher(isDark),
                  const SizedBox(height: 18),

                  // 1. Today's Target Card (for active Khatmah)
                  TodayTargetCard(
                    khatmah: activeKhatmah,
                    onReadInApp: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuranScreen(
                            initialPage: activeKhatmah.todayStartPage,
                          ),
                        ),
                      );
                    },
                    onLogExternal: () {
                      RecordProgressSheet.show(
                        context,
                        khatmah: activeKhatmah,
                        onConfirm: (from, to) {
                          context.read<KhatmahCubit>().logProgress(
                                fromPage: from,
                                toPage: to,
                              );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  // 2. General Progress Card (for active Khatmah)
                  KhatmahProgressCard(khatmah: activeKhatmah),
                  const SizedBox(height: 28),

                  // 3. Section Header: All User Khatmahs ("الختمات الموجودة")
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.auto_stories_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'الختمات الموجودة',
                                style: GoogleFonts.rubik(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${allKhatmahs.length}',
                                style: GoogleFonts.rubik(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => CreateKhatmahSheet.show(context),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(
                          'ختمة جديدة',
                          style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 4. List of all Khatmahs cards
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: allKhatmahs.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = allKhatmahs[index];
                      final isActive = item.id == activeKhatmah.id;

                      return _buildKhatmahCard(
                        context: context,
                        khatmah: item,
                        isActive: isActive,
                        isDark: isDark,
                      );
                    },
                  ),

                  const SizedBox(height: 24),
                  // 5. Add New Khatmah Full Button
                  ElevatedButton.icon(
                    onPressed: () => CreateKhatmahSheet.show(context),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                    label: Text(
                      'بدء خطة ختمة جديدة وتخصيص الورد',
                      style: GoogleFonts.rubik(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        }

        return Center(
          child: ElevatedButton(
            onPressed: () => context.read<KhatmahCubit>().loadCurrentKhatmah(),
            child: Text('تحميل بيانات الختمة', style: GoogleFonts.rubik()),
          ),
        );
      },
    );
  }

  /// 2. Hifz & Memorization Track View
  Widget _buildHifzContent(BuildContext context, bool isDark) {
    final wirdState = context.watch<WirdCubit>().state;
    final bool isPinned = wirdState is WirdLoaded &&
        wirdState.wirds.any((w) => w.type == 'hifz' || w.type == 'quran_hifz');

    return BlocConsumer<HifzCubit, HifzState>(
      listener: (context, state) {
        if (state is HifzError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message, style: GoogleFonts.rubik()),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is HifzLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (state is HifzLoaded) {
          final activePlan = state.activePlan;
          final allPlans = state.allPlans;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => context.read<HifzCubit>().loadCurrentPlan(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Dual Switcher at top
                  _buildTrackSwitcher(isDark),
                  const SizedBox(height: 18),

                  // 1. Today's Target Card (for active Hifz Plan)
                  TodayHifzTargetCard(
                    plan: activePlan,
                    isPinnedToWirds: isPinned,
                    onStartLiveVoiceRecitation: () {
                      LiveQuranRecitationSheet.show(context, plan: activePlan);
                    },
                    onOpenInMushaf: () {
                      final startPage = QuranDataSource.getPageForSurahAndAyah(
                        activePlan.surahNumber,
                        activePlan.startAyah,
                      );
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuranScreen(initialPage: startPage),
                        ),
                      );
                    },
                    onStartSheikhRepetition: () {
                      SheikhRepetitionSheet.show(context, plan: activePlan);
                    },
                    onStartSelfTest: () {
                      HifzSelfTestSheet.show(context, plan: activePlan);
                    },
                    onCustomizePlan: () {
                      CreateHifzPlanSheet.show(context);
                    },
                    onPinToDailyWirds: () {
                      if (isPinned) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'الورد مثبت بالفعل في قائمة أورادك اليومية',
                              style: GoogleFonts.rubik(),
                            ),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      } else {
                        context.read<WirdCubit>().addNewWird(
                              title:
                                  'حفظ سورة ${activePlan.surahName} (${activePlan.startAyah}-${activePlan.endAyah})',
                              type: 'hifz',
                              scheduleType: 'fixed_time',
                              fixedTime: '18:00',
                              targetUnits: activePlan.totalAyahs,
                              unitLabel: 'آية',
                              frequency: 'daily',
                            );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم تثبيت ورد الحفظ في أورادك اليومية بنجاح',
                              style: GoogleFonts.rubik(),
                            ),
                            backgroundColor: AppColors.primary,
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 28),

                  // 2. Section Header: All Hifz Plans ("خطط الحفظ والمراجعة")
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.psychology_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'خطط الحفظ والمراجعة',
                                style: GoogleFonts.rubik(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${allPlans.length}',
                                style: GoogleFonts.rubik(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => CreateHifzPlanSheet.show(context),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(
                          'خطة جديدة',
                          style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 3. List of all Hifz plans cards
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: allPlans.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = allPlans[index];
                      final isActive = item.id == activePlan.id;
                      return _buildHifzPlanCard(
                        context: context,
                        plan: item,
                        isActive: isActive,
                        isDark: isDark,
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // 4. Add New Hifz Plan Full Button
                  ElevatedButton.icon(
                    onPressed: () => CreateHifzPlanSheet.show(context),
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                    label: Text(
                      'تحديد ورد حفظ جديد مع الشيخ',
                      style: GoogleFonts.rubik(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        }

        return Center(
          child: ElevatedButton(
            onPressed: () => context.read<HifzCubit>().loadCurrentPlan(),
            child: Text('تحميل بيانات الحفظ', style: GoogleFonts.rubik()),
          ),
        );
      },
    );
  }

  Widget _buildHifzPlanCard({
    required BuildContext context,
    required HifzPlanEntity plan,
    required bool isActive,
    required bool isDark,
  }) {
    final progress = (plan.progressPercentage * 100).toStringAsFixed(0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : Colors.grey.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.bookmark_rounded,
                        color: isActive ? AppColors.primary : Colors.grey,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        plan.title,
                        style: GoogleFonts.rubik(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primary.withValues(alpha: 0.15)
                      : (isDark ? Colors.white10 : Colors.black12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isActive ? 'الخطة النشطة' : 'خطة سابقة',
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isActive
                        ? AppColors.primary
                        : (isDark ? Colors.white60 : Colors.black54),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Detail Chips
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildDetailChip(
                icon: Icons.menu_book_rounded,
                text: 'سورة ${plan.surahName}',
                isDark: isDark,
              ),
              _buildDetailChip(
                icon: Icons.format_list_numbered_rounded,
                text: 'الآيات ${plan.startAyah} - ${plan.endAyah}',
                isDark: isDark,
              ),
              _buildDetailChip(
                icon: Icons.repeat_rounded,
                text: '${plan.completedRepeats} / ${plan.targetRepeats} تكرارات',
                isDark: isDark,
              ),
              if (plan.masteryScore > 0)
                _buildDetailChip(
                  icon: Icons.star_rounded,
                  text: 'الإتقان ${plan.masteryScore}%',
                  isDark: isDark,
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress Bar
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: plan.progressPercentage.clamp(0.0, 1.0),
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.06),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isActive ? AppColors.primary : Colors.grey,
                    ),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$progress%',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isActive ? AppColors.primary : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Action row
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!isActive)
                ElevatedButton.icon(
                  onPressed: () {
                    context.read<HifzCubit>().activatePlan(plan.id);
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                  label: Text(
                    'تفعيل كورد نشط',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                )
              else ...[
                ElevatedButton.icon(
                  onPressed: () {
                    LiveQuranRecitationSheet.show(context, plan: plan);
                  },
                  icon: const Icon(Icons.mic_rounded, size: 16),
                  label: Text(
                    'تسميع صوتي',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    final startPage = QuranDataSource.getPageForSurahAndAyah(
                      plan.surahNumber,
                      plan.startAyah,
                    );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuranScreen(initialPage: startPage),
                      ),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, size: 15),
                  label: Text(
                    'المصحف',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    SheikhRepetitionSheet.show(context, plan: plan);
                  },
                  icon: const Icon(Icons.headset_rounded, size: 15),
                  label: Text(
                    'تكرار',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                    foregroundColor: AppColors.primary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
              IconButton(
                onPressed: () {
                  _showDeleteHifzPlanDialog(context, plan);
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: Colors.redAccent,
                tooltip: 'حذف الخطة',
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteHifzPlanDialog(BuildContext context, HifzPlanEntity plan) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'حذف خطة الحفظ',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من رغبتك في حذف "${plan.title}"؟',
          style: GoogleFonts.rubik(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<HifzCubit>().deletePlan(plan.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'حذف',
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKhatmahCard({
    required BuildContext context,
    required KhatmahEntity khatmah,
    required bool isActive,
    required bool isDark,
  }) {
    final progress = (khatmah.progressPercentage * 100).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : Colors.grey.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.bookmark_rounded,
                        color: isActive ? AppColors.primary : Colors.grey,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        khatmah.displayTitle,
                        style: GoogleFonts.rubik(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.primary.withValues(alpha: 0.15)
                      : (isDark ? Colors.white10 : Colors.black12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isActive ? 'الختمة النشطة' : 'ختمة غير نشطة',
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isActive
                        ? AppColors.primary
                        : (isDark ? Colors.white60 : Colors.black54),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Detail Chips
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildDetailChip(
                icon: Icons.calendar_today_rounded,
                text: 'المدة: ${khatmah.targetDays} يوماً',
                isDark: isDark,
              ),
              _buildDetailChip(
                icon: Icons.menu_book_rounded,
                text: 'الصفحة الحالية: ${khatmah.currentPage}',
                isDark: isDark,
              ),
              _buildDetailChip(
                icon: Icons.flag_rounded,
                text: 'البداية: ص ${khatmah.startPage}',
                isDark: isDark,
              ),
              _buildDetailChip(
                icon: Icons.track_changes_rounded,
                text: 'الورد: ${khatmah.dailyTargetPages} ص/يوم',
                isDark: isDark,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Progress Bar
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: khatmah.progressPercentage.clamp(0.0, 1.0),
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.06),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isActive ? AppColors.primary : Colors.grey,
                    ),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$progress%',
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isActive ? AppColors.primary : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Action row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (!isActive)
                ElevatedButton.icon(
                  onPressed: () {
                    context.read<KhatmahCubit>().setActiveKhatmah(khatmah.id);
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
                  label: Text(
                    'تفعيل كختمة أساسية',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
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
                  icon: const Icon(Icons.edit_note_rounded, size: 16),
                  label: Text(
                    'تسجيل قراءة الورد',
                    style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              IconButton(
                onPressed: () {
                  _showDeleteConfirmDialog(context, khatmah);
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                color: Colors.redAccent,
                tooltip: 'حذف الختمة',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailChip({
    required IconData icon,
    required String text,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey),
          const SizedBox(width: 4),
          Text(
            text,
            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmDialog(BuildContext context, KhatmahEntity khatmah) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'حذف الختمة',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من رغبتك في حذف "${khatmah.displayTitle}"؟ لا يمكن التراجع عن هذا الإجراء.',
          style: GoogleFonts.rubik(fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<KhatmahCubit>().deleteKhatmah(khatmah.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              'حذف',
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
