import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../auth/presentation/screens/login_screen.dart';
import '../../khatmah/presentation/screens/khatmah_screen.dart';
import '../../prayer_times/presentation/widgets/prayer_settings_sheet.dart';
import '../../prayer_times/presentation/cubit/prayer_times_cubit.dart';
import '../../prayer_times/presentation/cubit/prayer_times_state.dart';
import '../../prayer_times/services/notification_service.dart';
import '../widgets/home_hero_carousel.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../wird_manager/domain/entities/wird_entity.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../wird_manager/presentation/cubit/wird_state.dart';
import '../../wird_manager/presentation/widgets/add_wird_sheet.dart';
import '../../wird_manager/presentation/screens/all_wirds_screen.dart';
import '../../wird_manager/presentation/widgets/wird_card.dart';
import '../../wird_manager/presentation/widgets/wird_options_sheet.dart';
import '../../wird_manager/presentation/widgets/physical_mushaf_dialog.dart';
import '../widgets/daily_spiritual_audit_sheet.dart';
import '../widgets/permissions_onboarding_sheet.dart';
import '../widgets/ringtone_picker_sheet.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/services/ringtone_service.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../protection/presentation/cubit/protection_cubit.dart';
import '../../protection/presentation/cubit/protection_state.dart';
import '../../protection/presentation/screens/protection_dashboard_screen.dart';
import '../../protection/presentation/screens/app_management_screen.dart';
import '../../protection/presentation/screens/protection_settings_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PermissionsOnboardingSheet.showIfNeeded(context);
      PermissionManagerService.instance.autoStartGuardIfPermitted();
      WirdPursuitService.checkAndEnforcePursuit();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context);

    return Scaffold(
      body: BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is Unauthenticated) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          }
        },
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _HomeDashboardView(
              onNavigateToProfile: () => setState(() => _currentIndex = 4),
              onNavigateToProtection: () => setState(() => _currentIndex = 2),
            ),
            const QuranScreen(),
            const ProtectionDashboardScreen(),
            const KhatmahScreen(),
            const _ProfileSettingsView(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded, color: AppColors.primary),
              label: tr.translate('home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book_rounded, color: AppColors.primary),
              label: tr.translate('mushaf'),
            ),
            const NavigationDestination(
              icon: Icon(Icons.shield_outlined),
              selectedIcon: Icon(Icons.shield_rounded, color: AppColors.primary),
              label: 'درع الحماية',
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_stories_outlined),
              selectedIcon: const Icon(Icons.auto_stories_rounded, color: AppColors.primary),
              label: tr.translate('khatmahs'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded, color: AppColors.primary),
              label: tr.translate('profile'),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- HOME DASHBOARD TAB -----------------
class _HomeDashboardView extends StatelessWidget {
  final VoidCallback? onNavigateToProfile;
  final VoidCallback? onNavigateToProtection;

  const _HomeDashboardView({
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Daily Inspiration Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary,
                    AppColors.primary.withValues(alpha: 0.88),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome, color: AppColors.accent, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr.translate('inspiration'),
                          style: GoogleFonts.rubik(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr.translate('hadith_sub'),
                          style: GoogleFonts.rubik(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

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
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.checklist_rounded, color: AppColors.primary, size: 18),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          tr.translate('daily_wirds'),
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.rubik(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => Navigator.push(context, AllWirdsScreen.route()),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.settings_outlined, size: 14, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          'إعدادات الأوراد ⚙️',
                          style: GoogleFonts.rubik(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _openAddWirdSheet(context, initialType: 'quran'),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_circle_rounded, size: 14, color: AppColors.accent),
                        const SizedBox(width: 4),
                        Text(
                          tr.translate('add_wird'),
                          style: GoogleFonts.rubik(
                            color: AppColors.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 11.5,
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
                    label: '+ ورد النوم والسكينة',
                    icon: Icons.bedtime_rounded,
                    color: const Color(0xFF3F51B5),
                    onTap: () => _openAddWirdSheet(context, initialType: 'sleep'),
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
                    label: '+ ورد قرآن',
                    icon: Icons.menu_book_rounded,
                    color: AppColors.primary,
                    onTap: () => _openAddWirdSheet(context, initialType: 'quran'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: '+ مقطع يوتيوب',
                    icon: Icons.play_circle_fill_rounded,
                    color: const Color(0xFFE53935),
                    onTap: () => _openAddWirdSheet(context, initialType: 'youtube'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: '+ عادة أو ذكر',
                    icon: Icons.check_circle_rounded,
                    color: AppColors.accent,
                    onTap: () => _openAddWirdSheet(context, initialType: 'custom'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: '+ ورد حديث',
                    icon: Icons.format_quote_rounded,
                    color: const Color(0xFF8E24AA),
                    onTap: () => _openAddWirdSheet(context, initialType: 'hadith'),
                    isDark: isDark,
                  ),
                  const SizedBox(width: 8),
                  _buildQuickAddPill(
                    context: context,
                    label: '+ قراءة كتب',
                    icon: Icons.auto_stories_rounded,
                    color: const Color(0xFF1E88E5),
                    onTap: () => _openAddWirdSheet(context, initialType: 'reading'),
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
                        onTap: () => WirdOptionsSheet.show(context, wird: wird),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.25 : 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.rubik(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : color,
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

        // 1. Overdue Alert
        if (overdueWird != null) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF8C3E14), Color(0xFF5C2607)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepOrange.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: InkWell(
              onTap: () => WirdOptionsSheet.show(context, wird: overdueWird!),
              borderRadius: BorderRadius.circular(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.alarm_on_rounded, color: Color(0xFFFFB74D), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تذكير بورد متأخر: ${overdueWird.title}',
                          style: GoogleFonts.rubik(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'حان وقته ولم يُنجز بعد • خذ دقائق لربك وسيرتاح قلبك',
                          style: GoogleFonts.rubik(fontSize: 11, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
                ],
              ),
            ),
          );
        }

        // 2. Currently Due Alert
        if (activeNowWird != null) {
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
            child: InkWell(
              onTap: () => WirdOptionsSheet.show(context, wird: activeNowWird!),
              borderRadius: BorderRadius.circular(16),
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
                  const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
                ],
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
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : AppColors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black26 : AppColors.primary.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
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
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (isProtected ? AppColors.accent : Colors.orange).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isProtected ? Icons.shield_rounded : Icons.shield_outlined,
                        color: isProtected ? AppColors.accent : Colors.orange,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                isProtected ? 'درع الحماية والاستقامة' : 'درع الحماية متوقف',
                                style: GoogleFonts.rubik(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.goldBonus.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$streak يوم ثبات',
                                  style: GoogleFonts.rubik(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.goldBonus,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'حظر المواقع الإباحية والتطبيقات مع الاستعاذة والذكر الصوتي',
                            style: GoogleFonts.rubik(
                              fontSize: 11,
                              color: AppColors.textSecondaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: AppColors.accent,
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

// ----------------- COMPLETE PROFILE & SETTINGS TAB -----------------
class _ProfileSettingsView extends StatelessWidget {
  const _ProfileSettingsView();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final tr = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.translate('settings'), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        builder: (context, state) {
          String name = 'مستخدم وِرد';
          String email = 'user@wird.app';
          bool notifEnabled = true;
          bool soundEnabled = true;

          if (state is Authenticated) {
            name = state.user.name;
            email = state.user.email;
            notifEnabled = state.user.notificationsEnabled;
            soundEnabled = state.user.soundEnabled;
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            children: [
              // 1. USER PROFILE CARD (With Edit Profile Option)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withValues(alpha: 0.25) : AppColors.primary.withValues(alpha: 0.05),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: isDark ? AppColors.cardDark : AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(Icons.person, color: AppColors.primary, size: 38),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.rubik(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            email,
                            style: GoogleFonts.rubik(fontSize: 13, color: AppColors.textSecondaryLight),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: AppColors.accent),
                      tooltip: tr.translate('edit_profile'),
                      onPressed: () => _showEditProfileDialog(context, name, email),
                    ),

                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 2. LANGUAGE SWITCHER (العربية / English)
              _buildSectionTitle(tr.translate('language')),
              const SizedBox(height: 8),
              BlocBuilder<LocaleCubit, Locale>(
                builder: (context, locale) {
                  return Container(
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.language_rounded, color: AppColors.primary),
                          title: Text(tr.translate('language'), style: GoogleFonts.rubik()),
                          subtitle: Text(
                            locale.languageCode == 'ar' ? 'العربية' : 'English',
                            style: GoogleFonts.rubik(color: AppColors.accent, fontWeight: FontWeight.bold),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildLangChip(
                                context,
                                code: 'ar',
                                label: 'عربي',
                                isSelected: locale.languageCode == 'ar',
                              ),
                              const SizedBox(width: 8),
                              _buildLangChip(
                                context,
                                code: 'en',
                                label: 'EN',
                                isSelected: locale.languageCode == 'en',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // 3. THEME SELECTION (Default = Device/System Theme)
              _buildSectionTitle(tr.translate('appearance')),
              const SizedBox(height: 8),
              BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, themeMode) {
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildThemeSegment(
                                context,
                                label: 'الهاتف (System)',
                                icon: Icons.phone_android_rounded,
                                isSelected: themeMode == ThemeMode.system,
                                onTap: () => context.read<ThemeCubit>().setTheme(ThemeMode.system),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildThemeSegment(
                                context,
                                label: 'فاتح',
                                icon: Icons.light_mode_rounded,
                                isSelected: themeMode == ThemeMode.light,
                                onTap: () => context.read<ThemeCubit>().setTheme(ThemeMode.light),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildThemeSegment(
                                context,
                                label: 'داكن',
                                icon: Icons.dark_mode_rounded,
                                isSelected: themeMode == ThemeMode.dark,
                                onTap: () => context.read<ThemeCubit>().setTheme(ThemeMode.dark),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // 4. NOTIFICATIONS & SOUNDS
              _buildSectionTitle(tr.translate('notifications')),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                      title: Text(tr.translate('enable_notifications'), style: GoogleFonts.rubik()),
                      trailing: Switch(
                        value: notifEnabled,
                        activeThumbColor: AppColors.accent,
                        onChanged: (val) {
                          context.read<AuthCubit>().updateSettings(notificationsEnabled: val);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.volume_up_outlined, color: AppColors.primary),
                      title: Text(tr.translate('sound_effects'), style: GoogleFonts.rubik()),
                      trailing: Switch(
                        value: soundEnabled,
                        activeThumbColor: AppColors.accent,
                        onChanged: (val) {
                          context.read<AuthCubit>().updateSettings(soundEnabled: val);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.ring_volume_rounded, color: AppColors.accent),
                      title: Text('تجربة رنين المنبه (بعد 10 ثوانٍ)', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('اضغط هنا، واقفل الأبليكيشن فوراً لتجربة رنين المنبه في الخلفية', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.play_arrow_rounded, color: AppColors.accent),
                      onTap: () async {
                        await NotificationService.instance.testAlarmInSeconds(seconds: 10);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم ضبط المنبه بعد 10 ثوانٍ! اقفل الأبليكيشن الآن أو ضع الهاتف في جيبك'),
                              backgroundColor: AppColors.primary,
                              duration: Duration(seconds: 4),
                            ),
                          );
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.music_note_rounded, color: AppColors.accent),
                      title: Text('صوت ورنات المنبه وحارس الوقت', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: FutureBuilder<RingtoneItem>(
                        future: RingtoneService.instance.getSelectedRingtone(),
                        builder: (context, snap) {
                          final title = snap.data?.title ?? 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';
                          return Text('الرنة الحالية: $title', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey));
                        },
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () async {
                        await RingtonePickerSheet.show(context);
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.security_rounded, color: AppColors.primary),
                      title: Text('صلاحيات الحماية وحارس الوقت', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('التحكم في أذونات الموقع، التنبيهات، وقفل السوشيال ميديا', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () => PermissionsOnboardingSheet.showManually(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.notifications_active_rounded, color: AppColors.accent),
                      title: Text('تجربة رسالة حارس السوشيال ميديا', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('إظهار التنبيه العائم الآن لتجربة شكله وصوته', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.play_arrow_rounded, color: AppColors.accent),
                      onTap: () async {
                        await PermissionManagerService.instance.testSocialReminderMessage();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم إرسال رسالة التنبيه العائمة الآن'),
                              backgroundColor: AppColors.primary,
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 4.6 SMART PROTECTION SYSTEM SECTION
              _buildSectionTitle('درع الحماية والاستقامة'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.shield_rounded, color: AppColors.accent),
                      title: Text('لوحة درع الحماية والإحصائيات', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('حظر المواقع الإباحية، التطبيقات، وإحصائيات الاستعاذة', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProtectionDashboardScreen()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.app_blocking_rounded, color: AppColors.primary),
                      title: Text('إدارة التطبيقات المحظورة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('قائمة التطبيقات الممنوعة وتحديد مدة الحظر', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AppManagementScreen()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.security_rounded, color: AppColors.primary),
                      title: Text('إعدادات درع الحماية وحظر الفتن الكاملة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('حظر السوشيال ميديا وقت الصلاة والورد، تطبيقات الفتن، وفلترة DNS', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 4.5 PRAYER TIMES & AZAN SETTINGS
              _buildSectionTitle('مواقيت الصلاة والأذان'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.location_on_rounded, color: AppColors.primary),
                      title: Text('الموقع الجغرافي للمواقيت', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
                        builder: (context, state) {
                          final service = context.read<PrayerTimesCubit>().service;
                          return Text(
                            service.savedFullAddress,
                            style: GoogleFonts.rubik(fontSize: 12),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => PrayerSettingsSheet.show(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.volume_up_rounded, color: AppColors.primary),
                      title: Text('صوت المؤذن وتنبيه الاستعداد', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
                        builder: (context, state) {
                          final service = context.read<PrayerTimesCubit>().service;
                          String voiceName = 'الحرم المكي الشريف';
                          if (service.savedAzanVoice == 'refaat') voiceName = 'الشيخ محمد رفعت';
                          if (service.savedAzanVoice == 'madinah') voiceName = 'المسجد النبوي';
                          if (service.savedAzanVoice == 'abdulbasit') voiceName = 'الشيخ عبد الباسط';
                          if (service.savedAzanVoice == 'alafasy') voiceName = 'الشيخ العفاسي';
                          return Text(
                            'المؤذن: $voiceName (مع إمكانية الاستماع)',
                            style: GoogleFonts.rubik(fontSize: 12),
                          );
                        },
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => PrayerSettingsSheet.show(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
                      title: Text('نظام الورد الذكي بعد الصلاة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '15 د إقامة + 20 د صلاة = تذكيرك بالورد فور فتح الهاتف',
                        style: GoogleFonts.rubik(fontSize: 12),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'نشط',
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ),

                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 5. FOCUS MODE & SOCIAL BLOCKER
              _buildSectionTitle(tr.translate('focus_mode')),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.block_rounded, color: AppColors.primary),
                      title: Text(tr.translate('focus_mode'), style: GoogleFonts.rubik()),
                      subtitle: Text(tr.translate('focus_mode_desc'), style: GoogleFonts.rubik(fontSize: 12)),
                      trailing: Switch(
                        value: true,
                        activeThumbColor: AppColors.accent,
                        onChanged: (val) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم تفعيل وضع حظر المشتتات')),
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.timer_outlined, color: AppColors.primary),
                      title: Text(tr.translate('pre_alarm'), style: GoogleFonts.rubik()),
                      trailing: Text('10 ${tr.translate('minutes')}', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                    ),

                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 6. CLOUD SYNC & BACKUP
              _buildSectionTitle(tr.translate('cloud_sync')),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: ListTile(
                  leading: const Icon(Icons.cloud_sync_rounded, color: AppColors.primary),
                  title: Text(tr.translate('cloud_sync'), style: GoogleFonts.rubik()),
                  subtitle: Text(tr.translate('last_sync'), style: GoogleFonts.rubik(fontSize: 12)),
                  trailing: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تمت مزامنة بيانات الختمة والأوراد مع السيرفر بنجاح'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(tr.translate('sync_now'), style: GoogleFonts.rubik(fontSize: 12)),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 7. APP INFO & SUPPORT
              _buildSectionTitle(tr.translate('app_version')),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.15),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(AssetConstants.logo, fit: BoxFit.contain),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('تطبيق وِرد', style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text('زادُك اليومي من القرآن والحديث والذكر', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.share_outlined, color: AppColors.primary),
                      title: Text(tr.translate('share_app'), style: GoogleFonts.rubik()),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ رابط مشاركة التطبيق!')),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                      title: Text(tr.translate('privacy_policy'), style: GoogleFonts.rubik()),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            title: const Text('سياسة الخصوصية'),
                            content: const Text('تطبيق وِرْد يحترم خصوصيتك بالكامل، كافة بياناتك مشفرة ولا يتم مشاركتها إطلاقاً.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
                      title: Text(tr.translate('app_version'), style: GoogleFonts.rubik()),
                      trailing: Text('v1.0.0 (Clean Architecture)', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                    ),

                  ],
                ),
              ),
              const SizedBox(height: 26),

              // 8. LOGOUT BUTTON
              ElevatedButton.icon(
                onPressed: () => context.read<AuthCubit>().logout(),
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                label: Text(tr.translate('logout'), style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(height: 14),

              // 9. DELETE ACCOUNT BUTTON (App Store / Play Store Requirement)
              Center(
                child: TextButton(
                  onPressed: () => _confirmDeleteAccount(context, tr),
                  child: Text(
                    tr.translate('delete_account'),
                    style: GoogleFonts.rubik(color: Colors.red.shade400, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
    );
  }

  Widget _buildLangChip(BuildContext context, {required String code, required String label, required bool isSelected}) {
    return GestureDetector(
      onTap: () => context.read<LocaleCubit>().changeLocale(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.grey.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: GoogleFonts.rubik(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: isSelected ? Colors.white : AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSegment(BuildContext context, {
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.grey.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: isSelected ? Colors.white : AppColors.primary),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, String currentName, String currentEmail) {
    final nameCtrl = TextEditingController(text: currentName);
    final emailCtrl = TextEditingController(text: currentEmail);
    final tr = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(tr.translate('edit_profile'), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: tr.translate('name'),
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailCtrl,
              decoration: InputDecoration(
                labelText: tr.translate('email'),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.translate('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final newName = nameCtrl.text.trim();
              final newEmail = emailCtrl.text.trim();
              if (newName.isNotEmpty && newEmail.isNotEmpty) {
                Navigator.pop(ctx);
                context.read<AuthCubit>().updateProfile(newName, newEmail);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم تحديث البيانات بنجاح')),
                );
              }
            },
            child: Text(tr.translate('save_changes')),
          ),
        ],
      ),
    );
  }
  void _confirmDeleteAccount(BuildContext context, AppLocalizations tr) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(tr.translate('delete_account'), style: GoogleFonts.rubik(color: AppColors.error, fontWeight: FontWeight.bold)),
        content: Text(tr.translate('delete_confirm'), style: GoogleFonts.rubik(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.translate('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthCubit>().deleteAccount();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(tr.translate('delete_account')),
          ),
        ],
      ),
    );
  }
}