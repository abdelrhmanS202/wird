import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../auth/presentation/screens/login_screen.dart';
import '../../home/screens/main_navigation_screen.dart';
import '../../onboarding/presentation/screens/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _animController.forward();
    _awaitInitAndNavigate();
  }

  Future<void> _awaitInitAndNavigate() async {
    final authCubit = context.read<AuthCubit>();

    final minSplashFuture = Future<void>.delayed(const Duration(milliseconds: 1600));
    final onboardingFuture = OnboardingScreen.hasSeenOnboarding();
    final authReadyFuture = authCubit.state is AuthInitial
        ? authCubit.stream
            .firstWhere((state) => state is! AuthInitial)
            .timeout(const Duration(seconds: 5), onTimeout: () => authCubit.state)
        : Future<AuthState>.value(authCubit.state);

    final results = await Future.wait<dynamic>([
      minSplashFuture,
      onboardingFuture,
      authReadyFuture,
    ]);

    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;

    final hasSeenOnboarding = results[1] as bool;
    final authState = authCubit.state;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, animation, secondaryAnimation) {
          if (!hasSeenOnboarding) {
            return const OnboardingScreen();
          }
          if (authState is Authenticated) {
            return const MainNavigationScreen();
          }
          return const LoginScreen();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryAccent = isDark ? AppColors.accent : AppColors.primary;

    return Scaffold(
      backgroundColor: isDark ? AppColors.scaffoldDark : AppColors.scaffoldLight,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo Container with soft shadow, NO harsh border
                Container(
                  width: 140,
                  height: 140,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? Colors.black : AppColors.primary).withValues(alpha: isDark ? 0.35 : 0.1),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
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
                        size: 70,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                // App Name
                Text(
                  'وِرد',
                  style: GoogleFonts.rubik(
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                // Subtitle
                Text(
                  'رفيقك اليومي للقرآن والأوراد والبركة',
                  style: GoogleFonts.rubik(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 48),
                // Soft loading indicator
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor: AlwaysStoppedAnimation<Color>(primaryAccent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
