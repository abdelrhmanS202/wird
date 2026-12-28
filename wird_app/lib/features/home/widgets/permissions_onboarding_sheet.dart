import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/app_permissions_registry.dart';
import '../../../../core/theme/app_colors.dart';

class PermissionsOnboardingSheet extends StatefulWidget {
  final VoidCallback onCompleted;

  const PermissionsOnboardingSheet({super.key, required this.onCompleted});

  static Future<void> showIfNeeded(BuildContext context) async {
    final shouldShow = await AppPermissionsRegistry.shouldShowPermissionsDrawer();
    if (!shouldShow) return;

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PermissionsOnboardingSheet(
        onCompleted: () async {
          await AppPermissionsRegistry.markPermissionsDrawerShown();
          if (ctx.mounted) Navigator.pop(ctx);
        },
      ),
    );
  }

  static void showManually(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PermissionsOnboardingSheet(
        onCompleted: () => Navigator.pop(ctx),
      ),
    );
  }

  @override
  State<PermissionsOnboardingSheet> createState() => _PermissionsOnboardingSheetState();
}

class _PermissionsOnboardingSheetState extends State<PermissionsOnboardingSheet>
    with WidgetsBindingObserver {
  final Map<String, bool> _permissionStatus = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  static const Set<String> _androidOnlyPermissionIds = {
    'vpn',
    'accessibility',
    'usage_stats',
    'overlay',
    'battery',
  };

  List<AppPermissionDescriptor> get _platformPermissions {
    if (kIsWeb || !Platform.isAndroid) {
      return AppPermissionsRegistry.allPermissions
          .where((p) => !_androidOnlyPermissionIds.contains(p.id))
          .toList();
    }
    return AppPermissionsRegistry.allPermissions;
  }

  Future<void> _refreshPermissions() async {
    final map = <String, bool>{};
    for (final perm in _platformPermissions) {
      map[perm.id] = await perm.checkGranted();
    }
    if (mounted) {
      setState(() {
        _permissionStatus.clear();
        _permissionStatus.addAll(map);
        _isLoading = false;
      });
    }
  }

  Future<bool> _showAccessibilityProminentDisclosure() async {
    final tr = AppLocalizations.of(context);
    final accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            const Icon(Icons.accessibility_new_rounded, color: AppColors.primary, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr.translate('accessibility_disclosure_title'),
                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
        content: Text(
          tr.translate('accessibility_disclosure_body'),
          style: GoogleFonts.rubik(fontSize: 12.5, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr.translate('decline'), style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              tr.translate('agree_and_continue'),
              style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    return accepted == true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.scaffoldLight;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 25,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top drag bar
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Header
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(AssetConstants.logo, fit: BoxFit.contain),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'صلاحيات الحماية والوِرد',
                            style: GoogleFonts.rubik(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'تفعيل الصلاحيات لضمان التصفح الآمن ودقة مواقيت الصلاة والمنبه',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Dynamic Permissions List from AppPermissionsRegistry
                Expanded(
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: _platformPermissions.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = _platformPermissions[index];
                      final isGranted = _permissionStatus[item.id] == true;
                      return _buildPermissionCard(
                        item: item,
                        isGranted: isGranted,
                        cardBg: cardBg,
                        isDark: isDark,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),

                // Done Button
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: widget.onCompleted,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      'المتابعة إلى التطبيق',
                      style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildPermissionCard({
    required AppPermissionDescriptor item,
    required bool isGranted,
    required Color cardBg,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: item.iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(item.icon, color: item.iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.rubik(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    if (item.isCritical) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.accent : AppColors.primary).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'أساسي',
                          style: GoogleFonts.rubik(
                            fontSize: 9.5,
                            color: isDark ? AppColors.accent : AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: GoogleFonts.rubik(
                    fontSize: 11,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (isGranted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.accent),
                  const SizedBox(width: 4),
                  Text(
                    'مفعّل',
                    style: GoogleFonts.rubik(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            )
          else
            ElevatedButton(
              onPressed: () async {
                if (item.id == 'accessibility') {
                  final accepted = await _showAccessibilityProminentDisclosure();
                  if (!accepted) return;
                }
                await item.requestPermission();
                await _refreshPermissions();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                minimumSize: const Size(60, 32),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(
                'تفعيل',
                style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }
}
