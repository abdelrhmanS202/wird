import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/url_helper.dart';
import '../../../home/screens/main_navigation_screen.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  Future<void> _openExternalUrl(String url) async {
    await UrlHelper.launchMediaUrl(context, url);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('register'), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is Authenticated) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
              (route) => false,
            );
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message, style: GoogleFonts.rubik()), backgroundColor: AppColors.error),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        height: 80,
                        width: 80,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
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
                              size: 44,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      context.tr('register_subtitle'),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rubik(
                        fontSize: 15,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: context.tr('name'),
                        prefixIcon: Icon(
                          Icons.person_outline_rounded,
                          color: isDark ? AppColors.accent : AppColors.primary,
                        ),
                        fillColor: fieldBg,
                      ),
                      validator: (val) => val == null || val.isEmpty ? context.tr('name_required') : null,
                    ),
                    const SizedBox(height: 16),

                    // Email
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

                    // Password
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
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (val) => val == null || val.length < 6 ? context.tr('password_min') : null,
                    ),
                    const SizedBox(height: 28),

                    // Submit Button
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                if (_formKey.currentState!.validate()) {
                                  context.read<AuthCubit>().register(
                                        _nameController.text.trim(),
                                        _emailController.text.trim(),
                                        _passwordController.text,
                                      );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(color: AppColors.white)
                            : Text(
                                context.tr('create_account_now'),
                                style: GoogleFonts.rubik(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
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
          );
        },
      ),
    );
  }
}
