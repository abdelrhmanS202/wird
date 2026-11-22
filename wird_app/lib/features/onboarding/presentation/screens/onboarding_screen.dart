import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/screens/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  static const String keyHasSeenOnboarding = 'wird_has_seen_onboarding_v1';

  static Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyHasSeenOnboarding) ?? false;
  }

  static Future<void> markOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyHasSeenOnboarding, true);
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingItem> _pages = const [
    _OnboardingItem(
      icon: Icons.access_time_filled_rounded,
      secondaryIcon: Icons.menu_book_rounded,
      title: 'تنظيم الوقت والورد القرآني',
      highlightText: 'وردك اليومي.. بلا انقطاع',
      description:
          'حافظ على قراءة القرآن يومياً ومواقيت الصلاة، مع منبه موقظ ينبهك بالصوت والاهتزاز حتى والشاشة مغلقة، لتثبت على طاعتك.',
      accentColor: AppColors.primary,
    ),
    _OnboardingItem(
      icon: Icons.shield_rounded,
      secondaryIcon: Icons.public_off_rounded,
      title: 'درع الحماية وحظر الإباحيات',
      highlightText: 'عفة وبصيرة وحفظ للقلب',
      description:
          'فلترة تلقائية صارمة لحجب المواقع الإباحية ومحركات البحث المخلة عبر خوادم DNS العائلية والـ VPN المحلي لحماية عينك ونفسك.',
      accentColor: Color(0xFF0F5A3B),
    ),
    _OnboardingItem(
      icon: Icons.hourglass_bottom_rounded,
      secondaryIcon: Icons.block_rounded,
      title: 'حارس السوشيال ميديا والتطبيقات',
      highlightText: 'استعد تركيزك ووقتك الثمين',
      description:
          'قفل تلقائي لتطبيقات التواصل وقت الورد، وتنبيهات عائمة تذكرك بالاستعاذة والاستغفار كلما طال تصفحك لتستيقظ من الغفلة.',
      accentColor: Color(0xFF1B5E20),
    ),
    _OnboardingItem(
      icon: Icons.auto_stories_rounded,
      secondaryIcon: Icons.verified_rounded,
      title: 'الختمات وثبات الاستقامة',
      highlightText: 'معاً على طريق الهدى',
      description:
          'شارك في ختمات جماعية مع صحبة صالحة، وتابع أيام استقامتك المتواصلة وعداد الذكر لترتقي بهمّتك يوماً بعد يوم.',
      accentColor: AppColors.primary,
    ),
  ];

  Future<void> _completeOnboarding() async {
    await OnboardingScreen.markOnboardingSeen();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, anim, secAnim) => const LoginScreen(),
        transitionsBuilder: (context, animation, secAnim, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  void _onNextTap() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: isDark ? AppColors.scaffoldDark : AppColors.scaffoldLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar: Skip button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // App mark
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(AssetConstants.logo, fit: BoxFit.contain),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'وِرْد',
                        style: GoogleFonts.rubik(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  if (!isLastPage)
                    TextButton(
                      onPressed: _completeOnboarding,
                      child: Text(
                        'تخطي',
                        style: GoogleFonts.rubik(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white60 : AppColors.textSecondaryLight,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 36),
                ],
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemBuilder: (context, index) {
                  final item = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Central Visual Icon Card (Simple, no outline)
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: item.accentColor.withValues(alpha: isDark ? 0.2 : 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              item.icon,
                              size: 72,
                              color: isDark ? AppColors.accent : item.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 34),

                        // Highlight Pill
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: item.accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.highlightText,
                            style: GoogleFonts.rubik(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.accent : item.accentColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Title
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.rubik(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Description
                        Text(
                          item.description,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.rubik(
                            fontSize: 14,
                            height: 1.6,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Navigation & Dots Indicator
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  // Smooth Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final isSelected = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 6,
                        width: isSelected ? 24 : 6,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : (isDark ? Colors.white24 : Colors.grey.withValues(alpha: 0.3)),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),

                  // Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _onNextTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLastPage ? 'ابدأ الآن' : 'التالي',
                            style: GoogleFonts.rubik(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            isLastPage ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingItem {
  final IconData icon;
  final IconData secondaryIcon;
  final String title;
  final String highlightText;
  final String description;
  final Color accentColor;

  const _OnboardingItem({
    required this.icon,
    required this.secondaryIcon,
    required this.title,
    required this.highlightText,
    required this.description,
    required this.accentColor,
  });
}
