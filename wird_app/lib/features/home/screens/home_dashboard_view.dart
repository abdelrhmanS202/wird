import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/utils/url_helper.dart';
import '../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../adhkar/presentation/screens/adhkar_screen.dart';
import '../../hadith/presentation/screens/hadith_reader_screen.dart';
import '../../reading/presentation/screens/book_reading_screen.dart';
import '../../sleep/presentation/screens/sleep_wird_screen.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../protection/presentation/cubit/protection_cubit.dart';
import '../../protection/presentation/cubit/protection_state.dart';
import '../../protection/presentation/screens/protection_dashboard_screen.dart';
import '../../wird_manager/domain/entities/wird_entity.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../wird_manager/presentation/cubit/wird_state.dart';
import '../../wird_manager/presentation/screens/all_wirds_screen.dart';
import '../../wird_manager/presentation/widgets/add_wird_sheet.dart';
import '../../wird_manager/presentation/widgets/physical_mushaf_dialog.dart';
import '../../wird_manager/presentation/widgets/wird_card.dart';
import '../../wird_manager/presentation/widgets/wird_options_sheet.dart';
import '../widgets/daily_spiritual_audit_sheet.dart';
import '../widgets/home_hero_carousel.dart';

class HomeDashboardView extends StatelessWidget {
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToProtection;

  const HomeDashboardView({
    super.key,
    this.onNavigateToProfile,
    this.onNavigateToProtection,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tr = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  AssetConstants.logo,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.menu_book_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              tr.translate('app_name'),
              style: GoogleFonts.rubik(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
              ),
            ),
          ],
        ),
        actions: [
          // Instant Theme Switcher Button
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              final isCurrentlyDark = themeMode == ThemeMode.dark;
              return IconButton(
                icon: Icon(
                  isCurrentlyDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: isCurrentlyDark ? AppColors.goldBonus : AppColors.primary,
                ),
                tooltip: isCurrentlyDark ? tr.translate('light_theme') : tr.translate('dark_theme'),
                onPressed: () => context.read<ThemeCubit>().toggleTheme(),
              );
            },
          ),
          // User Avatar & Menu
          BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              String userName = tr.translate('greeting');
              if (state is Authenticated) {
                userName = state.user.name;
              }
              return PopupMenuButton<String>(
                tooltip: tr.translate('settings'),
                icon: CircleAvatar(
                  radius: 17,
                  backgroundColor: isDark ? AppColors.cardDark : AppColors.primary.withValues(alpha: 0.1),
                  child: const Icon(Icons.person, color: AppColors.primary, size: 20),
                ),
                onSelected: (val) {
                  if (val == 'logout') {
                    context.read<AuthCubit>().logout();
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    enabled: false,
                    child: Text(
                      userName,
                      style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
                        const SizedBox(width: 8),
                        Text(tr.translate('logout'), style: GoogleFonts.rubik(color: AppColors.error)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          try {
            final syncService = di.sl<OfflineSyncService>();
            await syncService.syncPendingData();
          } catch (_) {}
          if (context.mounted) {
            await context.read<WirdCubit>().loadWirds();
          }
          if (context.mounted) {
            await context.read<KhatmahCubit>().loadCurrentKhatmah();
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Refined Daily Inspiration Bar (Calm, Elegant & Spiritual)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF13251D) : const Color(0xFFF5EFE3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white10 : const Color(0xFFE4DAC7),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.goldBonus.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: AppColors.goldBonus, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.translate('inspiration'),
                          style: GoogleFonts.rubik(
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr.translate('hadith_sub'),
                          style: GoogleFonts.rubik(
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Smart Protection Shield Entry Banner
            _buildProtectionBanner(context, isDark),

            // Unified Swipable Hero Carousel (Prayer Times, Current Wird, Add Wird)
            HomeHeroCarousel(
              onOpenPrayerSettings: onNavigateToProfile,
            ),
            const SizedBox(height: 24),

            // Daily Wirds Section Header
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.checklist_rounded, color: AppColors.primary, size: 17),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          tr.translate('daily_wirds'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      BlocBuilder<WirdCubit, WirdState>(
                        builder: (context, state) {
                          if (state is WirdLoaded) {
                            final total = state.wirds.where((w) => w.isDueToday).length;
                            final completed = state.wirds.where((w) => w.isDueToday && w.isCompletedToday).length;
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: (completed == total && total > 0)
                                    ? AppColors.primary.withValues(alpha: 0.15)
                                    : (isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.05)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$completed / $total',
                                style: GoogleFonts.rubik(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: (completed == total && total > 0)
                                      ? AppColors.primary
                                      : (isDark ? Colors.white70 : AppColors.textSecondaryLight),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // Compact "إدارة الأوراد"
                InkWell(
                  onTap: () => Navigator.push(context, AllWirdsScreen.route()),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF13251D) : const Color(0xFFF0EBE1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark ? Colors.white10 : const Color(0xFFE2D8C6),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.tune_rounded, size: 12, color: AppColors.primary),
                        const SizedBox(width: 2),
                        Text(
                          'إدارة',
                          style: GoogleFonts.rubik(
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Compact "+ إضافة ورد"
                InkWell(
                  onTap: () => _openAddWirdSheet(context, initialType: 'quran'),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, size: 13, color: Colors.white),
                        const SizedBox(width: 2),
                        Text(
                          tr.translate('add_wird'),
                          style: GoogleFonts.rubik(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Optimized Quick Add Shortcuts Bar
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildQuickAddPill(
                    context: context,
                    label: 'قائمة كل الأوراد',
                    icon: Icons.list_alt_rounded,
                    color: AppColors.primary,
                    onTap: () => Navigator.push(context, AllWirdsScreen.route()),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: 'أذكار الصباح والمساء',
                    icon: Icons.auto_awesome_rounded,
                    color: AppColors.goldBonus,
                    onTap: () => _quickAddAndOpenWird(
                      context,
                      type: 'adhkar',
                      title: 'أذكار الصباح والمساء',
                      scheduleType: 'prayer_linked',
                      prayerName: 'الفجر',
                      offsetMinutes: 20,
                      targetUnits: 1,
                      unitLabel: 'جلسة ذكر',
                      screenBuilder: (id) => AdhkarScreen(linkedWirdId: id),
                    ),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: 'ورد النوم والسكينة',
                    icon: Icons.bedtime_rounded,
                    color: const Color(0xFF3F51B5),
                    onTap: () => _quickAddAndOpenWird(
                      context,
                      type: 'sleep',
                      title: 'ورد النوم والسكينة',
                      scheduleType: 'fixed_time',
                      fixedTime: '22:30',
                      targetUnits: 1,
                      unitLabel: 'جلسة سكينة',
                      screenBuilder: (id) => SleepWirdScreen(linkedWirdId: id),
                    ),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: 'محاسبة النفس الليلية',
                    icon: Icons.psychology_rounded,
                    color: AppColors.goldBonus,
                    onTap: () => DailySpiritualAuditSheet.show(context),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: 'ورد الحديث (رياض الصالحين)',
                    icon: Icons.format_quote_rounded,
                    color: const Color(0xFF8E24AA),
                    onTap: () => _quickAddAndOpenWird(
                      context,
                      type: 'hadith',
                      title: 'رياض الصالحين',
                      scheduleType: 'fixed_time',
                      fixedTime: '08:00',
                      targetUnits: 3,
                      unitLabel: 'أحاديث',
                      screenBuilder: (id) => HadithReaderScreen(linkedWirdId: id, targetUnits: 3),
                    ),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: 'ورد قراءة الكتب النافعة',
                    icon: Icons.auto_stories_rounded,
                    color: const Color(0xFF1E88E5),
                    onTap: () => _quickAddAndOpenWird(
                      context,
                      type: 'reading',
                      title: 'ورد قراءة الكتب',
                      scheduleType: 'fixed_time',
                      fixedTime: '20:00',
                      targetUnits: 10,
                      unitLabel: 'صفحات',
                      screenBuilder: (id) => BookReadingScreen(linkedWirdId: id, targetPages: 10),
                    ),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: '+ إضافة ورد للجدول',
                    icon: Icons.add_circle_outline_rounded,
                    color: AppColors.primary,
                    onTap: () => _openAddWirdSheet(context),
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Pending Physical Pledge Alert Banner
            BlocBuilder<WirdCubit, WirdState>(
              builder: (context, state) {
                if (state is WirdLoaded) {
                  final pendingWirds = state.wirds.where((w) => w.pendingPhysicalPledge).toList();
                  if (pendingWirds.isNotEmpty) {
                    final pendingWird = pendingWirds.first;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF8A5A1A), Color(0xFF5A3A0E)],
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amber.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_user_rounded, color: AppColors.accent, size: 26),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تأكيد قراءة وردك من المصحف الخاص',
                                  style: GoogleFonts.rubik(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'من ص ${pendingWird.todayStartPage} إلى ص ${pendingWird.todayEndPage} • اضغط للإشهاد',
                                  style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => PhysicalMushafDialog.show(context, wird: pendingWird),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(
                              'إشهاد وتأكيد',
                              style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                }
                return const SizedBox.shrink();
              },
            ),

            // Smart In-App Alert & Dhikr Reminder Banner (Overdue, Now Due, or Dhikr)
            _buildSmartWirdReminderBanner(context, isDark),

            // Wirds List
            BlocBuilder<WirdCubit, WirdState>(
              builder: (context, state) {
                if (state is WirdLoading) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  );
                }

                if (state is WirdLoaded) {
                  final dueWirds = state.wirds.where((w) => w.isDueToday).toList();

                  if (dueWirds.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(26),
                      alignment: Alignment.center,
                      child: Text(
                        'لا توجد أوراد مقررة لليوم المبارك',
                        style: GoogleFonts.rubik(color: AppColors.textSecondaryLight),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: dueWirds.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final wird = dueWirds[index];
                      return WirdCard(
                        wird: wird,
                        enableDismissible: false,
                        onTap: () => _openWirdContent(context, wird),
                        onOptionsTap: () => WirdOptionsSheet.show(context, wird: wird),
                        onLongPress: () => WirdOptionsSheet.show(context, wird: wird),
                        onToggle: () => context.read<WirdCubit>().toggleComplete(wird.id),
                      );
                    },
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    ),
  );
  }

  void _openAddWirdSheet(BuildContext context, {String initialType = 'quran'}) {
    AddWirdSheet.show(
      context,
      initialType: initialType,
      onSave: ({
        required String title,
        required String type,
        required String scheduleType,
        String? fixedTime,
        String? prayerName,
        int offsetMinutes = 0,
        int preAlarmMinutes = 10,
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
  }

  void _openWirdContent(BuildContext context, WirdEntity wird) {
    final type = wird.type.toLowerCase();
    final title = wird.title.toLowerCase();

    if (type == 'quran' || title.contains('قرآن') || title.contains('قران')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => QuranScreen(
            initialPage: wird.currentPage,
            wirdId: wird.id,
            targetUnits: wird.targetUnits,
          ),
        ),
      );
    } else if (type == 'hadith' ||
        title.contains('حديث') ||
        title.contains('رياض') ||
        title.contains('الأربعين') ||
        title.contains('صحيح') ||
        title.contains('نبوي')) {
      Navigator.push(
        context,
        HadithReaderScreen.route(
          linkedWirdId: wird.id,
          targetUnits: wird.targetUnits,
        ),
      );
    } else if (type == 'adhkar' ||
        title.contains('أذكار') ||
        title.contains('اذكار') ||
        title.contains('ذكر') ||
        title.contains('صباح') ||
        title.contains('مساء')) {
      final isMasaa = title.contains('مساء') || title.contains('المساء');
      Navigator.push(
        context,
        AdhkarScreen.route(
          initialCategory: isMasaa ? 'masaa' : 'sabah',
          linkedWirdId: wird.id,
        ),
      );
    } else if (type == 'sleep' ||
        title.contains('نوم') ||
        title.contains('سكينة')) {
      Navigator.push(
        context,
        SleepWirdScreen.route(linkedWirdId: wird.id),
      );
    } else if (type == 'reading' ||
        title.contains('قراءة') ||
        title.contains('كتاب') ||
        title.contains('كتب')) {
      Navigator.push(
        context,
        BookReadingScreen.route(
          linkedWirdId: wird.id,
          targetPages: wird.targetUnits,
        ),
      );
    } else if (type == 'youtube' || (wird.mediaLink != null && wird.mediaLink!.isNotEmpty)) {
      UrlHelper.launchMediaUrl(context, wird.mediaLink);
    } else {
      WirdOptionsSheet.show(context, wird: wird);
    }
  }

  void _quickAddAndOpenWird(
    BuildContext context, {
    required String type,
    required String title,
    required String scheduleType,
    String? fixedTime,
    String? prayerName,
    int offsetMinutes = 0,
    required int targetUnits,
    required String unitLabel,
    required Widget Function(int? wirdId) screenBuilder,
  }) {
    final wirdState = context.read<WirdCubit>().state;
    int? matchedWirdId;

    List<WirdEntity> knownWirds = [];
    if (wirdState is WirdLoaded) {
      knownWirds = wirdState.wirds;
    }

    final existing = knownWirds.where((w) {
      final wType = w.type.toLowerCase().trim();
      final wTitle = w.title.toLowerCase().trim();
      if (wType == type.toLowerCase().trim()) return true;
      if (type == 'hadith' && (wTitle.contains('حديث') || wTitle.contains('رياض'))) return true;
      if (type == 'adhkar' && (wTitle.contains('أذكار') || wTitle.contains('اذكار'))) return true;
      if (type == 'sleep' && (wTitle.contains('نوم') || wTitle.contains('سكينة'))) return true;
      if (type == 'reading' && (wTitle.contains('قراءة') || wTitle.contains('كتاب'))) return true;
      return false;
    }).toList();

    if (existing.isNotEmpty) {
      matchedWirdId = existing.first.id;
    }

    if (matchedWirdId == null && wirdState is! WirdLoading) {
      // Add it to the daily schedule so it's persisted locally immediately!
      context.read<WirdCubit>().addNewWird(
            title: title,
            type: type,
            scheduleType: scheduleType,
            fixedTime: fixedTime,
            prayerName: prayerName,
            offsetMinutes: offsetMinutes,
            targetUnits: targetUnits,
            unitLabel: unitLabel,
            frequency: 'daily',
            durationPlan: 'lifetime',
          );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تمت إضافة $title إلى جدول أورادك اليومية بنجاح ✨',
            style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screenBuilder(matchedWirdId)),
    );
  }

  Widget _buildQuickAddPill({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF13251D) : const Color(0xFFF3ECE0),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2D8C6),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.rubik(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmartWirdReminderBanner(BuildContext context, bool isDark) {
    return BlocBuilder<WirdCubit, WirdState>(
      builder: (context, state) {
        if (state is! WirdLoaded) return const SizedBox.shrink();

        WirdEntity? overdueWird;
        WirdEntity? activeNowWird;
        final now = DateTime.now();

        for (final w in state.wirds.where((w) => w.isDueToday && !w.isCompletedToday)) {
          if (w.scheduleType == 'fixed_time' && w.fixedTime != null && w.fixedTime!.contains(':')) {
            try {
              final parts = w.fixedTime!.split(':');
              final hour = int.parse(parts[0].trim());
              final min = int.parse(parts[1].trim());
              final dt = DateTime(now.year, now.month, now.day, hour, min);
              final diffMin = now.difference(dt).inMinutes;

              if (diffMin >= 15) {
                overdueWird ??= w;
              } else if (diffMin >= -15 && diffMin < 15) {
                activeNowWird ??= w;
              }
            } catch (_) {}
          }
        }

        // 1. Gentle Reminder for Due/Overdue Wird (Warm Amber & Encouraging)
        if (overdueWird != null) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8A5223), Color(0xFF683B14)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8A5223).withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openWirdContent(context, overdueWird!),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.alarm_on_rounded, color: Color(0xFFFFD54F), size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'تذكير بورد اليوم: ${overdueWird.title}',
                              style: GoogleFonts.rubik(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'حان موعده المبارك • خذ دقائق لربك وسيرتاح قلبك',
                              style: GoogleFonts.rubik(fontSize: 11, color: Colors.white.withValues(alpha: 0.85)),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left_rounded, color: Colors.white70, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        // 2. Currently Due Alert
        if (activeNowWird != null) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF135A37), Color(0xFF0C3822)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openWirdContent(context, activeNowWird!),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.access_time_filled_rounded, color: AppColors.accent, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'حان الآن موعد: ${activeNowWird.title}',
                              style: GoogleFonts.rubik(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'أقبل على وردك بنية خالصة وبركة في وقتك',
                              style: GoogleFonts.rubik(fontSize: 11, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left_rounded, color: Colors.white70, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        // 3. Peaceful Dhikr Reminder of Allah
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF16251E) : const Color(0xFFF6F3EB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? Colors.white10 : const Color(0xFFE5DDD0),
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾ • سبحان الله وبحمده، سبحان الله العظيم',
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.rubik(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProtectionBanner(BuildContext context, bool isDark) {
    return BlocBuilder<ProtectionCubit, ProtectionState>(
      builder: (context, state) {
        bool isProtected = true;
        int streak = 1;
        if (state is ProtectionLoaded) {
          isProtected = state.isOverallProtected;
          streak = state.stats.streakDays;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (isProtected ? AppColors.primary : Colors.orange).withValues(alpha: isDark ? 0.2 : 0.1),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black12 : AppColors.primary.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onNavigateToProtection ?? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProtectionDashboardScreen()),
                );
              },
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: (isProtected ? AppColors.accent : Colors.orange).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isProtected ? Icons.shield_rounded : Icons.shield_outlined,
                        color: isProtected ? AppColors.accent : Colors.orange,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isProtected ? 'درع الحماية والاستقامة مفعل' : 'درع الحماية متوقف - اضغط للتفعيل',
                        style: GoogleFonts.rubik(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.goldBonus.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$streak يوم ثبات',
                        style: GoogleFonts.rubik(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.goldBonus,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 20,
                      color: AppColors.textSecondaryLight,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
