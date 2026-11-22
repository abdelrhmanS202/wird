import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';

class GoogleAccountPickerSheet extends StatefulWidget {
  final Function(String name, String email) onSelectAccount;

  const GoogleAccountPickerSheet({super.key, required this.onSelectAccount});

  static void show(BuildContext context, {required Function(String name, String email) onSelectAccount}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GoogleAccountPickerSheet(onSelectAccount: onSelectAccount),
    );
  }

  @override
  State<GoogleAccountPickerSheet> createState() => _GoogleAccountPickerSheetState();
}

class _GoogleAccountPickerSheetState extends State<GoogleAccountPickerSheet> {
  final _customEmailController = TextEditingController();
  bool _showCustomInput = false;

  @override
  void dispose() {
    _customEmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        18,
        24,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Google Header
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.network(
                'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/768px-Google_%22G%22_logo.svg.png',
                height: 26,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.g_mobiledata, color: Colors.blue, size: 30),
              ),
              const SizedBox(width: 10),
              Text(
                'تسجيل الدخول باستخدام Google',
                style: GoogleFonts.rubik(
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'اختر حساباً للمتابعة إلى تطبيق وِرْد',
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              fontSize: 13,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 22),

          // Account 1
          _buildAccountTile(
            name: 'أحمد محمد',
            email: 'ahmed.mohamed@gmail.com',
            isDark: isDark,
            onTap: () {
              Navigator.pop(context);
              widget.onSelectAccount('أحمد محمد', 'ahmed.mohamed@gmail.com');
            },
          ),
          const SizedBox(height: 10),

          // Account 2
          _buildAccountTile(
            name: 'عبد الرحمن علي',
            email: 'abdelrahman.ali@gmail.com',
            isDark: isDark,
            onTap: () {
              Navigator.pop(context);
              widget.onSelectAccount('عبد الرحمن علي', 'abdelrahman.ali@gmail.com');
            },
          ),
          const SizedBox(height: 10),

          // Use another account
          if (!_showCustomInput)
            InkWell(
              onTap: () => setState(() => _showCustomInput = true),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF162B21) : const Color(0xFFF3ECE0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person_add_alt_1_rounded, size: 20, color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'استخدام حساب Google آخر...',
                      style: GoogleFonts.rubik(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            TextField(
              controller: _customEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'أدخل بريد Google الخاص بك',
                hintText: 'example@gmail.com',
                prefixIcon: const Icon(Icons.email_outlined, color: AppColors.primary),
                fillColor: isDark ? const Color(0xFF162B21) : const Color(0xFFF3ECE0),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                final email = _customEmailController.text.trim();
                if (email.isEmpty) return;
                Navigator.pop(context);
                final name = email.split('@').first;
                widget.onSelectAccount(name, email);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('المتابعة بهذا الحساب', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccountTile({
    required String name,
    required String email,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF162B21) : const Color(0xFFF3ECE0),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Text(
                name.isNotEmpty ? name[0] : 'G',
                style: GoogleFonts.rubik(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.rubik(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    ),
                  ),
                  Text(
                    email,
                    style: GoogleFonts.rubik(
                      fontSize: 12,
                      color: AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
