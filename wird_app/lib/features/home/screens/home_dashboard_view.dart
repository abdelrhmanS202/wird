import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/services/sunnah_reminders_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/utils/hijri_date_helper.dart';
import '../../../../core/utils/url_helper.dart';
import '../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../khatmah/presentation/cubit/khatmah_state.dart';
import '../../adhkar/presentation/screens/adhkar_screen.dart';
import '../../hadith/data/datasources/hadith_treasures_data.dart';
import '../../hadith/presentation/screens/hadith_reader_screen.dart';
import '../../hadith/presentation/screens/hadith_treasures_screen.dart';
import '../../reading/presentation/screens/book_reading_screen.dart';
import '../../sleep/presentation/screens/sleep_wird_screen.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../prayer_times/presentation/screens/qibla_compass_screen.dart';
import '../../wird_manager/domain/entities/wird_entity.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../wird_manager/presentation/cubit/wird_state.dart';
import '../../wird_manager/presentation/screens/all_wirds_screen.dart';
import '../../wird_manager/presentation/widgets/add_wird_sheet.dart';
import '../../wird_manager/presentation/widgets/physical_mushaf_dialog.dart';
import '../../wird_manager/presentation/widgets/voice_oath_verification_dialog.dart';
import '../../wird_manager/presentation/widgets/wird_card.dart';
import '../../wird_manager/presentation/widgets/wird_options_sheet.dart';
import '../widgets/daily_spiritual_audit_sheet.dart';
import '../widgets/home_hero_carousel.dart';
import 'achievements_dashboard_screen.dart';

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
    final hijriNow = HijriDateHelper.fromGregorian(DateTime.now());
    final hijriLabel = '${hijriNow.day} ${hijriNow.monthArabicName} ${hijriNow.year} هـ';

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 12,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              padding: const EdgeInsets.all(2.5),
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
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr.translate('app_name'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.rubik(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      height: 1.1,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    ),
                  ),
                  Text(
                    hijriLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.rubik(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Achievements & Monthly Progress Dashboard Button
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(
              Icons.insights_rounded,
              size: 21,
              color: isDark ? AppColors.goldBonus : AppColors.primary,
            ),
            tooltip: 'لوحة الإنجازات والتقارير',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AchievementsDashboardScreen()),
              );
            },
          ),
          // Live Interactive Qibla Compass Button
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: Icon(
              Icons.explore_rounded,
              size: 21,
              color: isDark ? AppColors.goldBonus : AppColors.primary,
            ),
            tooltip: 'بوصلة القبلة',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QiblaCompassScreen()),
              );
            },
          ),
          // Instant Theme Switcher Button
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              final isCurrentlyDark = Theme.of(context).brightness == Brightness.dark;
              return IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: Icon(
                  isCurrentlyDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  size: 21,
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
                padding: EdgeInsets.zero,
                icon: CircleAvatar(
                  radius: 15,
                  backgroundColor: isDark ? AppColors.cardDark : AppColors.primary.withValues(alpha: 0.1),
                  child: const Icon(Icons.person, color: AppColors.primary, size: 18),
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
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          final authState = context.read<AuthCubit>().state;
          final isAuthenticatedUser = authState is Authenticated &&
              authState.user.id > 0 &&
              (authState.user.token?.isNotEmpty ?? false);
          if (isAuthenticatedUser) {
            try {
              final syncService = di.sl<OfflineSyncService>();
              await syncService.syncPendingData();
            } catch (_) {}
          }
          if (context.mounted) {
            await context.read<WirdCubit>().loadWirds();
          }
          if (context.mounted) {
            await context.read<KhatmahCubit>().loadCurrentKhatmah();
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width < 380 ? 12 : 16,
            vertical: 10,
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HomeTopCarouselCard(isDark: isDark),
            const SizedBox(height: 10),
            _HomeKhatmahCard(isDark: isDark),
            const SizedBox(height: 10),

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

            // Quick Access Actions: قائمة كل الأوراد & ورد محاسبة النفس الليلية
            Row(
              children: [
                Expanded(
                  child: _buildQuickActionCard(
                    context: context,
                    label: 'قائمة كل الأوراد',
                    icon: Icons.list_alt_rounded,
                    color: AppColors.primary,
                    onTap: () => Navigator.push(context, AllWirdsScreen.route()),
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildQuickActionCard(
                    context: context,
                    label: 'محاسبة النفس الليلية',
                    icon: Icons.psychology_rounded,
                    color: AppColors.goldBonus,
                    onTap: () => DailySpiritualAuditSheet.show(context),
                    isDark: isDark,
                  ),
                ),
              ],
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
                        onToggle: () {
                          if (!wird.isCompletedToday) {
                            VoiceOathVerificationDialog.show(context, wird: wird);
                          } else {
                            context.read<WirdCubit>().toggleComplete(wird.id);
                          }
                        },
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
  }

  void _openWirdContent(BuildContext context, WirdEntity wird) {
    final type = wird.type.toLowerCase().trim();
    final title = wird.title.toLowerCase();

    switch (type) {
      case 'quran':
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
        return;
      case 'hadith':
        Navigator.push(
          context,
          HadithReaderScreen.route(
            linkedWirdId: wird.id,
            targetUnits: wird.targetUnits,
          ),
        );
        return;
      case 'adhkar':
        final isMasaa = title.contains('مساء') || title.contains('المساء');
        Navigator.push(
          context,
          AdhkarScreen.route(
            initialCategory: isMasaa ? 'masaa' : 'sabah',
            linkedWirdId: wird.id,
          ),
        );
        return;
      case 'sleep':
        Navigator.push(
          context,
          SleepWirdScreen.route(linkedWirdId: wird.id),
        );
        return;
      case 'reading':
        Navigator.push(
          context,
          BookReadingScreen.route(
            linkedWirdId: wird.id,
            targetPages: wird.targetUnits,
          ),
        );
        return;
      case 'youtube':
        UrlHelper.launchMediaUrl(context, wird.mediaLink);
        return;
      case 'custom':
      default:
        if (wird.mediaLink != null && wird.mediaLink!.trim().isNotEmpty) {
          UrlHelper.launchMediaUrl(context, wird.mediaLink);
        } else {
          WirdOptionsSheet.show(context, wird: wird);
        }
        return;
    }
  }

  Widget _buildQuickActionCard({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF13251D) : const Color(0xFFF3ECE0),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2D8C6),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.rubik(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : AppColors.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

}

class _HomeTopCarouselCard extends StatefulWidget {
  final bool isDark;

  const _HomeTopCarouselCard({required this.isDark});

  @override
  State<_HomeTopCarouselCard> createState() => _HomeTopCarouselCardState();
}

class _HomeTopCarouselCardState extends State<_HomeTopCarouselCard> {
  final PageController _pageController = PageController();
  late final Future<SunnahRemindersConfig> _sunnahConfigFuture;
  int _currentPage = 0;
  Timer? _autoTimer;
  int _slideCount = 1;

  @override
  void initState() {
    super.initState();
    _sunnahConfigFuture = SunnahRemindersService.instance.load();
    _autoTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || _slideCount <= 1 || !_pageController.hasClients) return;
      final next = (_currentPage + 1) % _slideCount;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SunnahRemindersConfig>(
      future: _sunnahConfigFuture,
      builder: (context, snapshot) {
        final config = snapshot.data ?? const SunnahRemindersConfig();
        return BlocBuilder<WirdCubit, WirdState>(
          builder: (context, wirdState) {
            int overdueWirdCount = 0;
            if (wirdState is WirdLoaded) {
              final now = DateTime.now();
              for (final w in wirdState.wirds) {
                if (!w.isDueToday || w.isCompletedToday) continue;
                final timeStr = w.fixedTime;
                if (timeStr == null || timeStr.isEmpty) continue;
                final parts = timeStr.split(':');
                if (parts.length == 2) {
                  final h = int.tryParse(parts[0]);
                  final m = int.tryParse(parts[1]);
                  if (h != null && m != null) {
                    final sched = DateTime(now.year, now.month, now.day, h, m);
                    if (now.isAfter(sched.add(const Duration(minutes: 30)))) {
                      overdueWirdCount++;
                    }
                  }
                }
              }
            }

            final sunnahBanners = SunnahRemindersService.instance.getActiveHomeBanners(
              config,
              hasActiveKhatmah: false, // Khatmah has its own dedicated card below
              overdueWirdCount: overdueWirdCount,
            );

            final hourOffset = DateTime.now().hour % HadithTreasuresData.items.length;
            final hadithSlides = [
              HadithTreasuresData.items[hourOffset],
              HadithTreasuresData.items[(hourOffset + 1) % HadithTreasuresData.items.length],
              HadithTreasuresData.items[(hourOffset + 2) % HadithTreasuresData.items.length],
            ];

            final slides = <({String title, String subtitle, IconData icon, String? hadithId, bool isAlert, Color accent})>[
              for (final b in sunnahBanners)
                (
                  title: b.title,
                  subtitle: b.subtitle,
                  icon: b.icon,
                  hadithId: null,
                  isAlert: b.isAlert,
                  accent: b.accentColor,
                ),
              for (final h in hadithSlides)
                (
                  title: h.title,
                  subtitle: h.rewardSummary,
                  icon: Icons.auto_awesome_rounded,
                  hadithId: h.id,
                  isAlert: false,
                  accent: AppColors.goldBonus,
                ),
            ];

            _slideCount = slides.length;
            final safeIndex = _currentPage.clamp(0, slides.length - 1);
            final currentSlide = slides[safeIndex];
            final isAlertActive = currentSlide.isAlert;
            const alertRed = Color(0xFFC62828);

            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              decoration: BoxDecoration(
                color: isAlertActive
                    ? (widget.isDark ? const Color(0xFF2B1215) : const Color(0xFFFDF0F0))
                    : (widget.isDark ? const Color(0xFF13251D) : const Color(0xFFF9F4EA)),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isAlertActive
                      ? alertRed.withValues(alpha: widget.isDark ? 0.75 : 0.65)
                      : (widget.isDark ? Colors.white10 : const Color(0xFFE7DEC9)),
                  width: isAlertActive ? 1.4 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isAlertActive
                        ? alertRed.withValues(alpha: 0.14)
                        : Colors.black.withValues(alpha: widget.isDark ? 0.16 : 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 78,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: slides.length,
                      onPageChanged: (idx) => setState(() => _currentPage = idx),
                      itemBuilder: (ctx, idx) {
                        final slide = slides[idx];
                        final slideIconColor = slide.isAlert ? alertRed : slide.accent;
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: slide.hadithId != null
                              ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => HadithTreasuresScreen(
                                        initialHadithId: slide.hadithId,
                                      ),
                                    ),
                                  )
                              : null,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    slide.isAlert ? Icons.alarm_rounded : slide.icon,
                                    color: slideIconColor,
                                    size: 17,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      slide.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.rubik(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                        height: 1.2,
                                        color: slide.isAlert
                                            ? (widget.isDark ? const Color(0xFFFF8A80) : alertRed)
                                            : (widget.isDark
                                                ? AppColors.textPrimaryDark
                                                : AppColors.primary),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                slide.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.rubik(
                                  fontSize: 11,
                                  height: 1.25,
                                  color: widget.isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(slides.length, (idx) {
                      final active = idx == safeIndex;
                      final dotAlert = slides[idx].isAlert;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: active ? 14 : 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: active
                              ? (dotAlert ? alertRed : AppColors.primary)
                              : (dotAlert
                                  ? alertRed.withValues(alpha: 0.45)
                                  : AppColors.goldBonus.withValues(alpha: 0.35)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _HomeKhatmahCard extends StatelessWidget {
  final bool isDark;

  const _HomeKhatmahCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<KhatmahCubit, KhatmahState>(
      builder: (context, state) {
        if (state is! KhatmahLoaded || state.khatmah.isCompleted) {
          return const SizedBox.shrink();
        }
        final khatmah = state.khatmah;
        final progress = khatmah.progressPercentage.clamp(0.0, 1.0);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isDark ? Colors.white10 : const Color(0xFFEAE3D5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (khatmah.title != null && khatmah.title!.isNotEmpty)
                              ? khatmah.title!
                              : 'ورد ختمتك اليوم',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'ورد اليوم ${khatmah.dailyTargetPages} صفحة • المتبقي ${khatmah.remainingPages} صفحة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => QuranScreen(initialPage: khatmah.todayStartPage),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'اقرأ الآن',
                          style: GoogleFonts.rubik(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.chevron_right_rounded, size: 14),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: isDark
                      ? Colors.white.withValues(alpha: 0.1)
                      : AppColors.primary.withValues(alpha: 0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
