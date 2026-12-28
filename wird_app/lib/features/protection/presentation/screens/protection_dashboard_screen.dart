import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/protection_cubit.dart';
import '../cubit/protection_state.dart';
import '../widgets/add_temptation_app_sheet.dart';
import '../widgets/spiritual_deactivation_challenge_dialog.dart';
import 'app_management_screen.dart';
import 'protection_settings_screen.dart';

class ProtectionDashboardScreen extends StatelessWidget {
  const ProtectionDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'درع الحماية والاستقامة',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.security_rounded, color: AppColors.primary),
            tooltip: 'إعدادات درع الحماية والفتن',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: BlocBuilder<ProtectionCubit, ProtectionState>(
        builder: (context, state) {
          if (state is ProtectionLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (state is! ProtectionLoaded) {
            return Center(
              child: ElevatedButton.icon(
                onPressed: () => context.read<ProtectionCubit>().loadProtectionData(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
              ),
            );
          }

          final stats = state.stats;
          final isProtected = state.isOverallProtected;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => context.read<ProtectionCubit>().loadProtectionData(),
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              children: [
                if (state.permissions['accessibility'] != true) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF332005) : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFFB74D)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Color(0xFFE65100), size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'تفعيل إذن إمكانية الوصول (Accessibility)',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFFE65100)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'يلزم تفعيل هذا الإذن لرصد الروابط في كروم وحظر التطبيقات فوراً عند فتحها',
                                style: GoogleFonts.rubik(fontSize: 11, color: isDark ? Colors.white70 : const Color(0xFF5D4037)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE65100),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
                            );
                          },
                          child: Text('تفعيل', style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],

                // 1. HERO SHIELD BANNER (Soft gradient, no harsh border, no emojis)
                _buildHeroShieldBanner(context, isProtected, stats.streakDays),
                const SizedBox(height: 18),

                // 2. STATISTICS COUNTERS ROW
                _buildStatsGrid(context, stats, cardBg, isDark),
                const SizedBox(height: 22),

                // 3. WORSHIP & TEMPTATIONS SPECIALIZED SHIELD
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'أوقات العبادة ومصيدة الفتن',
                        style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'الإعدادات الكاملة',
                        style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _buildWorshipAndTemptationCards(context, state, cardBg, isDark),
                const SizedBox(height: 22),

                // 4. CORE PROTECTION PILLARS
                Text(
                  'محاور الحماية العامة',
                  style: GoogleFonts.rubik(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const SizedBox(height: 10),
                _buildPillarsList(context, state, cardBg, isDark),
                const SizedBox(height: 22),

                // 5. ACTION & TEST SHORTCUTS
                Text(
                  'أدوات الحماية والتطبيقات',
                  style: GoogleFonts.rubik(fontSize: 14.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const SizedBox(height: 10),
                _buildActionCenter(context, state, cardBg, isDark),
                const SizedBox(height: 28),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeroShieldBanner(BuildContext context, bool isProtected, int streakDays) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: isProtected ? AppColors.primary : const Color(0xFF4A1818),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isProtected ? AppColors.primary : Colors.red).withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isProtected ? Icons.shield_rounded : Icons.shield_outlined,
                  color: isProtected ? AppColors.goldBonus : Colors.white70,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isProtected ? 'درع الحماية: نَشِط' : 'الحماية متوقفة',
                      style: GoogleFonts.rubik(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isProtected
                          ? 'نظام وِرد يرصد المواقع المحظورة ويذكرك بالاستعاذة والذكر'
                          : 'اضغط على المحاور أدناه لتفعيل الحظر وحفظ وقتك',
                      style: GoogleFonts.rubik(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.verified_rounded, color: AppColors.goldBonus, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$streakDays يوم من الثبات واليقظة',
                        style: GoogleFonts.rubik(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'خصوصية تامة',
                style: GoogleFonts.rubik(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, dynamic stats, Color cardBg, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            title: 'المواقع المحجوبة',
            count: stats.totalWebBlocks.toString(),
            icon: Icons.public_off_rounded,
            color: const Color(0xFFE53935),
            cardBg: cardBg,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            title: 'تطبيقات تم صدّها',
            count: stats.totalAppBlocks.toString(),
            icon: Icons.app_blocking_rounded,
            color: const Color(0xFFFB8C00),
            cardBg: cardBg,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            title: 'استعاذة وذكر',
            count: stats.completedReminders.toString(),
            icon: Icons.check_circle_rounded,
            color: AppColors.accent,
            cardBg: cardBg,
            isDark: isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String count,
    required IconData icon,
    required Color color,
    required Color cardBg,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            count,
            style: GoogleFonts.rubik(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildPillarsList(BuildContext context, ProtectionLoaded state, Color cardBg, bool isDark) {
    final settings = state.settings;

    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // 1. Web / DNS Protection (Asymmetric Friction)
          SwitchListTile(
            secondary: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.language_rounded, color: AppColors.primary, size: 20),
            ),
            title: Text('حجب المواقع الضارة (التصفح الآمن DNS)', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
            subtitle: Text('Cloudflare Family 1.1.1.3 • فلترة عائلية آمنة على المتصفحات', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
            value: settings.isWebProtectionEnabled,
            activeThumbColor: AppColors.accent,
            onChanged: (val) async {
              if (val) {
                context.read<ProtectionCubit>().toggleWebProtection(true);
              } else {
                final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                  context,
                  featureTitle: 'حجب المواقع الضارة (التصفح الآمن DNS)',
                );
                if (confirmed && context.mounted) {
                  context.read<ProtectionCubit>().toggleWebProtection(false);
                }
              }
            },
          ),
          const Divider(height: 1),

          // 2. App Protection (Asymmetric Friction)
          SwitchListTile(
            secondary: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.app_blocking_rounded, color: AppColors.accent, size: 20),
            ),
            title: Text('حظر تشغيل التطبيقات', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
            subtitle: Text('${state.blockedAppsCount} تطبيق محظور • إيقاف فوري وشاشة استعاذة', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
            value: settings.isAppProtectionEnabled,
            activeThumbColor: AppColors.accent,
            onChanged: (val) async {
              if (val) {
                context.read<ProtectionCubit>().toggleAppProtection(true);
              } else {
                final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                  context,
                  featureTitle: 'حظر تشغيل التطبيقات',
                );
                if (confirmed && context.mounted) {
                  context.read<ProtectionCubit>().toggleAppProtection(false);
                }
              }
            },
          ),
          const Divider(height: 1),

          // 3. Keyword & Search Filtering (Asymmetric Friction)
          SwitchListTile(
            secondary: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.goldBonus.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.search_off_rounded, color: AppColors.goldBonus, size: 20),
            ),
            title: Text('فلترة البحث الآمن والمحتوى غير اللائق', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
            subtitle: Text('رصد كلمات البحث غير المناسبة باللغتين تلقائياً في المتصفح', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
            value: settings.isKeywordFilteringEnabled,
            activeThumbColor: AppColors.accent,
            onChanged: (val) async {
              if (val) {
                context.read<ProtectionCubit>().toggleKeywordFiltering(true);
              } else {
                final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                  context,
                  featureTitle: 'فلترة البحث الآمن والمحتوى غير اللائق',
                );
                if (confirmed && context.mounted) {
                  context.read<ProtectionCubit>().toggleKeywordFiltering(false);
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionCenter(BuildContext context, ProtectionLoaded state, Color cardBg, bool isDark) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.checklist_rtl_rounded, color: AppColors.primary),
            title: Text('إدارة قائمة التطبيقات المحظورة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
            subtitle: Text('تحديد التطبيقات المراد الابتعاد عنها مع ضبط مدة الحظر', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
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
            leading: const Icon(Icons.record_voice_over_rounded, color: AppColors.goldBonus),
            title: Text('تجربة شاشة التذكير والاستعاذة والذكر', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
            subtitle: Text('اختبار نطق "أعوذ بالله" ثم "أستغفر الله" مع التحقق الصوتي', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
            trailing: const Icon(Icons.play_circle_fill_rounded, color: AppColors.goldBonus, size: 26),
            onTap: () {
              context.read<ProtectionCubit>().triggerTestReminder();
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.security_rounded, color: AppColors.primary),
            title: Text('إعدادات درع الحماية وحظر الفتن الكاملة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
            subtitle: Text('حظر السوشيال ميديا وقت الصلاة والورد، تطبيقات الفتن، وخوادم الحماية', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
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
    );
  }

  Widget _buildWorshipAndTemptationCards(BuildContext context, ProtectionLoaded state, Color cardBg, bool isDark) {
    final settings = state.settings;

    return Column(
      children: [
        // 1. Worship Time Shield Card (Prayer & Wird)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (settings.blockSocialDuringPrayer || settings.blockSocialDuringWird)
                  ? const Color(0xFFD4AF37).withValues(alpha: 0.35)
                  : Colors.grey.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.mosque_rounded, color: Color(0xFFB8860B), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حارس أوقات الصلاة والورد',
                          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'حظر السوشيال ميديا تماماً عند دخول موعد الصلاة أو الورد',
                          style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('تعديل', style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  // Prayer status chip
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: settings.blockSocialDuringPrayer
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            settings.blockSocialDuringPrayer ? Icons.check_circle_rounded : Icons.pause_circle_rounded,
                            size: 16,
                            color: settings.blockSocialDuringPrayer ? const Color(0xFF2E7D32) : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              settings.blockSocialDuringPrayer
                                  ? 'الصلاة: محظور (${settings.prayerBlockDurationMinutes} د)'
                                  : 'الصلاة: متوقف',
                              style: GoogleFonts.rubik(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: settings.blockSocialDuringPrayer ? const Color(0xFF2E7D32) : Colors.grey,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Wird status chip
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: settings.blockSocialDuringWird
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            settings.blockSocialDuringWird ? Icons.check_circle_rounded : Icons.pause_circle_rounded,
                            size: 16,
                            color: settings.blockSocialDuringWird ? const Color(0xFF2E7D32) : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              settings.blockSocialDuringWird
                                  ? 'الورد: محظور'
                                  : 'الورد: متوقف',
                              style: GoogleFonts.rubik(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: settings.blockSocialDuringWird ? const Color(0xFF2E7D32) : Colors.grey,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 2. Personal Temptations & Custom Blockers Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: settings.temptationApps.isNotEmpty
                  ? const Color(0xFFE53935).withValues(alpha: 0.35)
                  : Colors.grey.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.gpp_good_rounded, color: Color(0xFFE53935), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'قائمة الحماية والتركيز الشخصية',
                          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'تطبيقات ومواقع تختارها بنفسك لحجبها فوراً ومنع البحث عنها في المتصفح',
                          style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildSummaryBadge(
                    icon: Icons.apps_rounded,
                    label: '${settings.temptationApps.length} تطبيقات مخصصة',
                    color: const Color(0xFFE53935),
                  ),
                  _buildSummaryBadge(
                    icon: Icons.link_off_rounded,
                    label: '${settings.customWebsites.length} مواقع مخصصة',
                    color: AppColors.accent,
                  ),
                  _buildSummaryBadge(
                    icon: Icons.find_replace_rounded,
                    label: '${settings.customKeywords.length} كلمات بحث',
                    color: AppColors.goldBonus,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        AddTemptationAppSheet.show(
                          context,
                          installedApps: state.installedApps,
                          onAdd: (app) {
                            context.read<ProtectionCubit>().addTemptationApp(app);
                          },
                        );
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('+ إضافة تطبيق', style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFE53935),
                        side: const BorderSide(color: Color(0xFFE53935)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
                        );
                      },
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('إدارة القائمة', style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.rubik(fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}
