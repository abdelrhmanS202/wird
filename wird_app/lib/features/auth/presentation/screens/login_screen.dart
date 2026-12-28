import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/url_helper.dart';
import '../../../home/screens/main_navigation_screen.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '954407900690-jt3mdv25ghps6rncv2hdoesa5m66mgqa.apps.googleusercontent.com',
  );

  Future<void> _openExternalUrl(String url) async {
    await UrlHelper.launchMediaUrl(context, url);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Scaffold(
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is Authenticated) {
            // Navigate immediately to the main app!
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
              (route) => false,
            );
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message, style: GoogleFonts.rubik()),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo & Branding
                      Center(
                        child: Container(
                          height: 100,
                          width: 100,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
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
                                size: 50,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        context.tr('welcome_wird'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rubik(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr('login_subtitle'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.rubik(
                          fontSize: 14,
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                        ),
                      ),
                      const SizedBox(height: 36),

                      // Email Field
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: context.tr('email'),
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: isDark ? AppColors.accent : AppColors.primary,
                          ),
                          fillColor: fieldBg,
                        ),
                        validator: (val) => val == null || val.isEmpty ? context.tr('email_required') : null,
                      ),
                      const SizedBox(height: 16),

                      // Password Field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: context.tr('password'),
                          prefixIcon: Icon(
                            Icons.lock_outline_rounded,
                            color: isDark ? AppColors.accent : AppColors.primary,
                          ),
                          fillColor: fieldBg,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        validator: (val) => val == null || val.length < 6 ? context.tr('password_min') : null,
                      ),
                      const SizedBox(height: 24),

                      // Login Button
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isLoading
                              ? null
                              : () {
                                  if (_formKey.currentState!.validate()) {
                                    final email = _emailController.text.trim();
                                    final password = _passwordController.text;
                                    if (kDebugMode) {
                                      debugPrint('🔘 [Auth] Login button tapped');
                                    }
                                    context.read<AuthCubit>().login(
                                          email,
                                          password,
                                        );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    color: AppColors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  context.tr('login'),
                                  style: GoogleFonts.rubik(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Google Sign In (Hidden on iOS until Sign in with Apple is enabled per App Store Guideline 4.8)
                      if (kIsWeb || !Platform.isIOS) ...[
                        // Divider
                        Row(
                          children: [
                            Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.25))),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              child: Text(
                                context.tr('or_via'),
                                style: GoogleFonts.rubik(
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.25))),
                          ],
                        ),
                        const SizedBox(height: 18),

                        InkWell(
                          onTap: isLoading
                              ? null
                              : () async {
                                  if (kDebugMode) {
                                    debugPrint('🔘 [Auth] Google Sign-In tapped');
                                  }
                                  try {
                                    final googleSignIn = GoogleSignIn(
                                      scopes: ['email'],
                                      serverClientId: _googleServerClientId,
                                    );
                                    final account = await googleSignIn.signIn();
                                    if (account != null) {
                                      final auth = await account.authentication;
                                      final idToken = auth.idToken;
                                      if (kDebugMode) {
                                        debugPrint(
                                          '🎫 [Google SDK] idToken available: ${idToken != null && idToken.isNotEmpty}',
                                        );
                                      }
                                      if (idToken == null || idToken.isEmpty) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'تعذر التحقق من هوية حساب Google، يرجى المحاولة مرة أخرى.',
                                                style: GoogleFonts.rubik(),
                                              ),
                                              backgroundColor: AppColors.error,
                                            ),
                                          );
                                        }
                                        return;
                                      }
                                      if (context.mounted) {
                                        context.read<AuthCubit>().loginWithGoogle(
                                              name: account.displayName ?? context.tr('google_user'),
                                              email: account.email,
                                              idToken: idToken,
                                            );
                                      }
                                      return;
                                    } else {
                                      if (kDebugMode) {
                                        debugPrint('ℹ️ [Google SDK] User cancelled sign-in.');
                                      }
                                      return;
                                    }
                                  } catch (e) {
                                    if (kDebugMode) {
                                      debugPrint('⚠️ [Google SDK] Sign-in failed: $e');
                                    }
                                  }
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'تعذر الاتصال بخدمة تسجيل الدخول من Google، يرجى المحاولة مرة أخرى.',
                                        style: GoogleFonts.rubik(),
                                      ),
                                      backgroundColor: AppColors.error,
                                    ),
                                  );
                                },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: fieldBg,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? Colors.black.withValues(alpha: 0.2)
                                      : AppColors.primary.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.grey.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'G',
                                    style: GoogleFonts.rubik(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF4285F4),
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  context.tr('google_login'),
                                  style: GoogleFonts.rubik(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                      ],

                      // Continue as Guest Option
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () => context.read<AuthCubit>().continueAsGuest(),
                        child: Text(
                          context.tr('guest_mode'),
                          style: GoogleFonts.rubik(
                            color: AppColors.accent,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Don't have an account? Register
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            context.tr('no_account'),
                            style: GoogleFonts.rubik(
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              fontSize: 14,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const RegisterScreen()),
                              );
                            },
                            child: Text(
                              context.tr('register'),
                              style: GoogleFonts.rubik(
                                color: isDark ? AppColors.accent : AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Legal Links (Privacy Policy & Terms of Use)
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            context.tr('by_continuing_agree'),
                            style: GoogleFonts.rubik(
                              fontSize: 11.5,
                              color: isDark ? AppColors.textSecondaryDark : Colors.grey,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openExternalUrl(ApiEndpoints.privacyPolicyUrl),
                            child: Text(
                              context.tr('privacy_policy'),
                              style: GoogleFonts.rubik(
                                fontSize: 11.5,
                                color: isDark ? AppColors.accent : AppColors.primary,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                                decorationColor: isDark ? AppColors.accent : AppColors.primary,
                              ),
                            ),
                          ),
                          Text(
                            context.tr('and'),
                            style: GoogleFonts.rubik(
                              fontSize: 11.5,
                              color: isDark ? AppColors.textSecondaryDark : Colors.grey,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _openExternalUrl(ApiEndpoints.termsOfUseUrl),
                            child: Text(
                              context.tr('terms_of_use'),
                              style: GoogleFonts.rubik(
                                fontSize: 11.5,
                                color: isDark ? AppColors.accent : AppColors.primary,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                                decorationColor: isDark ? AppColors.accent : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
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
