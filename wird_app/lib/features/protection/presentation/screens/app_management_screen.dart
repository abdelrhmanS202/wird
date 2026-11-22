import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/blocked_app_entity.dart';
import '../cubit/protection_cubit.dart';
import '../cubit/protection_state.dart';
import '../widgets/spiritual_deactivation_challenge_dialog.dart';

class AppManagementScreen extends StatefulWidget {
  const AppManagementScreen({super.key});

  @override
  State<AppManagementScreen> createState() => _AppManagementScreenState();
}

class _AppManagementScreenState extends State<AppManagementScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'all'; // all, social, browser, blocked

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'إدارة التطبيقات المحظورة',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
        ),
      ),
      body: BlocBuilder<ProtectionCubit, ProtectionState>(
        builder: (context, state) {
          if (state is ProtectionLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (state is! ProtectionLoaded) {
            return Center(
              child: Text(
                'تعذر تحميل التطبيقات',
                style: GoogleFonts.rubik(color: AppColors.textSecondaryLight),
              ),
            );
          }

          final allApps = state.installedApps;
          final filtered = allApps.where((app) {
            final matchesSearch = app.appName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                app.packageName.toLowerCase().contains(_searchQuery.toLowerCase());

            if (!matchesSearch) return false;

            if (_selectedCategory == 'blocked') return app.isBlocked;
            if (_selectedCategory == 'social') return app.category == 'social';
            if (_selectedCategory == 'browser') return app.category == 'browser';
            return true;
          }).toList();

          final blockedCount = allApps.where((a) => a.isBlocked).length;

          return Column(
            children: [
              // Search & Filter Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: isDark ? AppColors.surfaceDark : AppColors.white,
                child: Column(
                  children: [
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن اسم التطبيق...',
                        hintStyle: GoogleFonts.rubik(color: Colors.grey, fontSize: 13),
                        prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                        filled: true,
                        fillColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildFilterChip('الكل (${allApps.length})', 'all'),
                          const SizedBox(width: 8),
                          _buildFilterChip('المحظورة ($blockedCount)', 'blocked'),
                          const SizedBox(width: 8),
                          _buildFilterChip('سوشيال ميديا', 'social'),
                          const SizedBox(width: 8),
                          _buildFilterChip('متصفحات', 'browser'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Apps List
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'لا توجد تطبيقات مطابقة',
                          style: GoogleFonts.rubik(color: AppColors.textSecondaryLight),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final app = filtered[index];
                          return _buildAppCard(context, app, isDark);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String label, String category) {
    final isSelected = _selectedCategory == category;
    return ChoiceChip(
      label: Text(label, style: GoogleFonts.rubik(fontSize: 12)),
      selected: isSelected,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimaryLight,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (val) {
        if (val) setState(() => _selectedCategory = category);
      },
    );
  }

  Widget _buildAppCard(BuildContext context, BlockedAppEntity app, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: app.iconBytes != null
              ? Image.memory(
                  app.iconBytes!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _buildFallbackIcon(app),
                )
              : _buildFallbackIcon(app),
        ),
        title: Text(
          app.appName,
          style: GoogleFonts.rubik(
            fontWeight: FontWeight.bold,
            fontSize: 14.5,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        subtitle: Text(
          app.isBlocked
              ? (app.blockInternetOnly ? 'محظور الإنترنت فقط' : 'محظور التشغيل بالكامل')
              : 'مسموح بالاستخدام',
          style: GoogleFonts.rubik(
            fontSize: 11.5,
            color: app.isBlocked ? AppColors.accent : Colors.grey,
          ),
        ),
        trailing: Switch(
          value: app.isBlocked,
          activeThumbColor: AppColors.accent,
          onChanged: (val) async {
            if (val) {
              // Quick Block (Instant)
              context.read<ProtectionCubit>().toggleAppBlock(app.packageName);
            } else {
              // Asymmetric Friction: Unblocking requires reflection challenge!
              final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                context,
                featureTitle: 'إلغاء حظر تطبيق ${app.appName}',
              );
              if (confirmed && context.mounted) {
                context.read<ProtectionCubit>().toggleAppBlock(app.packageName);
              }
            }
          },
        ),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Divider(height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'حظر الإنترنت فقط عن هذا التطبيق (VPN)',
                      style: GoogleFonts.rubik(fontSize: 12),
                    ),
                    Switch(
                      value: app.blockInternetOnly,
                      activeThumbColor: AppColors.goldBonus,
                      onChanged: app.isBlocked
                          ? (_) => context.read<ProtectionCubit>().toggleAppInternetOnly(app.packageName)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                          foregroundColor: AppColors.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => _showDurationPicker(context, app),
                        icon: const Icon(Icons.timer_outlined, size: 16),
                        label: Text(
                          app.blockedUntil != null
                              ? 'مؤقت حتى: ${_formatTime(app.blockedUntil!)}'
                              : 'تحديد مدة حظر مؤقتة',
                          style: GoogleFonts.rubik(fontSize: 11.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackIcon(BlockedAppEntity app) {
    return Container(
      width: 44,
      height: 44,
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Icon(
        app.category == 'social' ? Icons.people_outline : Icons.apps_rounded,
        color: AppColors.primary,
        size: 24,
      ),
    );
  }

  void _showDurationPicker(BuildContext context, BlockedAppEntity app) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('اختر مدة حظر ${app.appName}', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('حظر دائم ومستمر (موصى به)'),
                onTap: () {
                  context.read<ProtectionCubit>().setAppBlockDuration(app.packageName, 0);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('حظر لمدة ساعة واحدة (60 دقيقة)'),
                onTap: () {
                  context.read<ProtectionCubit>().setAppBlockDuration(app.packageName, 60);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('حظر لمدة ساعتين (120 دقيقة)'),
                onTap: () {
                  context.read<ProtectionCubit>().setAppBlockDuration(app.packageName, 120);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('حظر حتى نهاية اليوم (24 ساعة)'),
                onTap: () {
                  context.read<ProtectionCubit>().setAppBlockDuration(app.packageName, 1440);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
