import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../adhkar/presentation/screens/adhkar_hadith_hub_screen.dart';
import '../../adhkar/presentation/screens/adhkar_screen.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../auth/presentation/screens/login_screen.dart';
import '../../hifz/presentation/cubit/hifz_cubit.dart';
import '../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../khatmah/presentation/screens/khatmah_screen.dart';
import '../../prayer_times/presentation/screens/qibla_compass_screen.dart';
import '../../protection/presentation/cubit/protection_cubit.dart';
import '../../protection/presentation/screens/protection_dashboard_screen.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../sleep/presentation/screens/sleep_wird_screen.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../../wird_manager/presentation/cubit/wird_state.dart';
import '../../wird_manager/presentation/widgets/voice_oath_verification_dialog.dart';
import '../widgets/permissions_onboarding_sheet.dart';
import 'home_dashboard_view.dart';
import 'profile_settings_view.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _mushafControlsVisible = true;
  StreamSubscription? _widgetClickedSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncFromWidgetsAndReload();
        context.read<KhatmahCubit>().loadCurrentKhatmah();
        context.read<HifzCubit>().loadCurrentPlan();
        context.read<ProtectionCubit>().loadProtectionData();
      }
      PermissionsOnboardingSheet.showIfNeeded(context);
      PermissionManagerService.instance.autoStartGuardIfPermitted();

      // Handle Home Screen Widget click actions
      HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetLaunch);
      _widgetClickedSubscription = HomeWidget.widgetClicked.listen(_handleWidgetLaunch);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _syncFromWidgetsAndReload();
    }
  }

  Future<void> _syncFromWidgetsAndReload() async {
    try {
      final prefs = di.sl<SharedPreferences>();
      await prefs.reload();
      if (mounted) {
        final authState = context.read<AuthCubit>().state;
        final isAuthenticatedUser = authState is Authenticated &&
            authState.user.id > 0 &&
            (authState.user.token?.isNotEmpty ?? false);
        if (isAuthenticatedUser) {
          await di.sl<OfflineSyncService>().syncPendingData();
        }
      }
      if (mounted) {
        context.read<WirdCubit>().loadWirds();
        _checkTasbihMilestoneCelebration(prefs);
      }
    } catch (_) {}
  }

  Future<void> _checkTasbihMilestoneCelebration(SharedPreferences prefs) async {
    final now = DateTime.now();
    final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final savedDate = prefs.getString('DAILY_TASBEEH_DATE') ?? '';
    final count = savedDate == todayStr ? (prefs.getInt('DAILY_TASBEEH_COUNT') ?? 0) : 0;
    final celebratedDate = prefs.getString('SEBHA_500_INAPP_CELEBRATED_DATE') ?? '';

    if (count >= 500 && celebratedDate != todayStr && mounted) {
      await prefs.setString('SEBHA_500_INAPP_CELEBRATED_DATE', todayStr);
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: AppColors.goldBonus, size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ما شاء الله! إنجاز عظيم',
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
            ],
          ),
          content: Text(
            'بارك الله فيك! أتممت $count تسبيحة اليوم.\nاستمر على ذكر الله: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ".',
            style: GoogleFonts.rubik(fontSize: 14, height: 1.5),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              child: Text('الحمد لله، سأستمر', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }
  }

  void _handleWidgetLaunch(Uri? uri) {
    if (uri == null || !mounted) return;
    if (uri.host == 'open_quran') {
      final pageStr = uri.queryParameters['page'];
      final page = int.tryParse(pageStr ?? '') ?? 1;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => QuranScreen(initialPage: page)),
      );
    } else if (uri.host == 'open_prayer' || uri.host == 'open_hijri') {
      setState(() => _currentIndex = 0);
    } else if (uri.host == 'open_sebha') {
      setState(() => _currentIndex = 2);
    } else if (uri.host == 'open_qibla_compass') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const QiblaCompassScreen()),
      );
    } else if (uri.host == 'open_sleep_adhkar') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SleepWirdScreen()),
      );
    } else if (uri.host == 'open_sabah_adhkar') {
      Navigator.push(
        context,
        AdhkarScreen.route(initialCategory: 'sabah'),
      );
    } else if (uri.host == 'open_masaa_adhkar') {
      Navigator.push(
        context,
        AdhkarScreen.route(initialCategory: 'masaa'),
      );
    } else if (uri.host == 'verify_oath') {
      final idStr = uri.queryParameters['id'];
      final wirdId = int.tryParse(idStr ?? '');
      if (wirdId != null) {
        final state = context.read<WirdCubit>().state;
        if (state is WirdLoaded) {
          final matches = state.wirds.where((w) => w.id == wirdId).toList();
          if (matches.isNotEmpty && !matches.first.isCompletedToday) {
            VoiceOathVerificationDialog.show(context, wird: matches.first);
          }
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _widgetClickedSubscription?.cancel();
    super.dispose();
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
            HomeDashboardView(
              onNavigateToProfile: () => setState(() => _currentIndex = 4),
              onNavigateToProtection: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProtectionDashboardScreen()),
                );
              },
            ),
            QuranScreen(
              isTabActive: _currentIndex == 1,
              controlsVisible: _mushafControlsVisible,
              onControlsVisibilityChanged: (visible) {
                if (_mushafControlsVisible != visible) {
                  setState(() => _mushafControlsVisible = visible);
                }
              },
            ),
            const AdhkarHadithHubScreen(),
            const KhatmahScreen(),
            const ProfileSettingsView(),
          ],
        ),
      ),
      bottomNavigationBar: (_currentIndex == 1 && !_mushafControlsVisible)
          ? null
          : Builder(
              builder: (navCtx) {
                final isDark = Theme.of(navCtx).brightness == Brightness.dark;
                final screenWidth = MediaQuery.of(navCtx).size.width;
                final navFontSize = screenWidth < 360 ? 10.0 : 11.0;
                final navBg = isDark ? AppColors.surfaceDark : AppColors.white;

                return Container(
                  decoration: BoxDecoration(
                    color: navBg,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: MediaQuery(
                      data: MediaQuery.of(navCtx).copyWith(
                        textScaler: TextScaler.noScaling,
                      ),
                      child: NavigationBarTheme(
                        data: Theme.of(navCtx).navigationBarTheme.copyWith(
                              backgroundColor: navBg,
                              height: 64,
                              indicatorShape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                                final isSelected = states.contains(WidgetState.selected);
                                return GoogleFonts.rubik(
                                  fontSize: navFontSize,
                                  height: 1.15,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected
                                      ? (isDark ? AppColors.accent : AppColors.primary)
                                      : (isDark
                                          ? AppColors.textSecondaryDark
                                          : AppColors.textSecondaryLight),
                                );
                              }),
                            ),
                        child: NavigationBar(
                          selectedIndex: _currentIndex,
                          height: 64,
                          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                          onDestinationSelected: (idx) => setState(() {
                            _currentIndex = idx;
                          }),
                          destinations: [
                            NavigationDestination(
                              icon: const Icon(Icons.home_outlined, size: 22),
                              selectedIcon: Icon(
                                Icons.home_rounded,
                                size: 22,
                                color: isDark ? AppColors.accent : AppColors.primary,
                              ),
                              label: tr.translate('home'),
                            ),
                            NavigationDestination(
                              icon: const Icon(Icons.menu_book_outlined, size: 22),
                              selectedIcon: Icon(
                                Icons.menu_book_rounded,
                                size: 22,
                                color: isDark ? AppColors.accent : AppColors.primary,
                              ),
                              label: tr.translate('mushaf'),
                            ),
                            NavigationDestination(
                              icon: const Icon(Icons.auto_awesome_outlined, size: 22),
                              selectedIcon: Icon(
                                Icons.auto_awesome_rounded,
                                size: 22,
                                color: isDark ? AppColors.accent : AppColors.primary,
                              ),
                              label: tr.translate('adhkar'),
                            ),
                            NavigationDestination(
                              icon: const Icon(Icons.auto_stories_outlined, size: 22),
                              selectedIcon: Icon(
                                Icons.auto_stories_rounded,
                                size: 22,
                                color: isDark ? AppColors.accent : AppColors.primary,
                              ),
                              label: tr.translate('khatmahs'),
                            ),
                            NavigationDestination(
                              icon: const Icon(Icons.person_outline_rounded, size: 22),
                              selectedIcon: Icon(
                                Icons.person_rounded,
                                size: 22,
                                color: isDark ? AppColors.accent : AppColors.primary,
                              ),
                              label: tr.translate('profile'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
