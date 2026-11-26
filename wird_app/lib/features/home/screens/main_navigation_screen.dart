import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/services/wird_pursuit_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../auth/presentation/screens/login_screen.dart';
import '../../hifz/presentation/cubit/hifz_cubit.dart';
import '../../khatmah/presentation/cubit/khatmah_cubit.dart';
import '../../khatmah/presentation/screens/khatmah_screen.dart';
import '../../protection/presentation/cubit/protection_cubit.dart';
import '../../protection/presentation/screens/protection_dashboard_screen.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../widgets/permissions_onboarding_sheet.dart';
import 'home_dashboard_view.dart';
import 'profile_settings_view.dart';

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
      if (mounted) {
        context.read<WirdCubit>().loadWirds();
        context.read<KhatmahCubit>().loadCurrentKhatmah();
        context.read<HifzCubit>().loadCurrentPlan();
        context.read<ProtectionCubit>().loadProtectionData();
      }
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
            HomeDashboardView(
              onNavigateToProfile: () => setState(() => _currentIndex = 4),
              onNavigateToProtection: () => setState(() => _currentIndex = 2),
            ),
            const QuranScreen(),
            const ProtectionDashboardScreen(),
            const KhatmahScreen(),
            const ProfileSettingsView(),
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
