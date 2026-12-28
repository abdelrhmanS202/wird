import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/protection_cubit.dart';
import '../cubit/protection_state.dart';
import '../widgets/add_temptation_app_sheet.dart';
import '../widgets/spiritual_deactivation_challenge_dialog.dart';
import 'app_management_screen.dart';

class ProtectionSettingsScreen extends StatefulWidget {
  const ProtectionSettingsScreen({super.key});

  @override
  State<ProtectionSettingsScreen> createState() => _ProtectionSettingsScreenState();
}

class _ProtectionSettingsScreenState extends State<ProtectionSettingsScreen> with WidgetsBindingObserver {
  double? _draggingReminderInterval;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<ProtectionCubit>().refreshPermissions();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'إعدادات درع الحماية وحظر الفتن',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold),
        ),
      ),
      body: BlocBuilder<ProtectionCubit, ProtectionState>(
        builder: (context, state) {
          if (state is ProtectionLoading) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (state is! ProtectionLoaded) {
            return Center(
              child: Text(
                'تعذر تحميل الإعدادات',
                style: GoogleFonts.rubik(color: AppColors.textSecondaryLight),
              ),
            );
          }

          final settings = state.settings;
          final perms = state.permissions;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            children: [
              // 1. SPIRITUAL HEADER BANNER
              _buildSpiritualHeader(isDark),
              const SizedBox(height: 20),

              // 2. FLOATING SOCIAL REMINDER COOLDOWN (Prayer & Wird blocking moved to their own sections)
              _buildSectionTitle(
                'التذكير العائم أثناء تصفح السوشيال ميديا',
                subtitle: 'تذكير هادئ خارج أوقات الصلاة والورد (حظر وقت الصلاة في إعدادات الصلاة، وحظر وقت الورد في إعدادات الأوراد)',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // Reminder Cooldown Outside Worship Times
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'تكرار التذكير خارج أوقات الصلاة والورد',
                                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'كل ${(_draggingReminderInterval?.round() ?? settings.socialReminderIntervalMinutes)} دقيقة',
                                  style: GoogleFonts.rubik(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'تذكير هادئ يظهر كرسالة عائمة عند استمرار التصفح (من 1 إلى 40 دقيقة كحد أقصى)',
                            style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                          ),
                          const SizedBox(height: 10),
                          Slider(
                            value: (_draggingReminderInterval ?? settings.socialReminderIntervalMinutes.toDouble()).clamp(1.0, 40.0),
                            min: 1,
                            max: 40,
                            divisions: 39,
                            activeColor: AppColors.accent,
                            inactiveColor: Colors.grey.withValues(alpha: 0.3),
                            label: '${(_draggingReminderInterval?.round() ?? settings.socialReminderIntervalMinutes)} دقيقة',
                            onChanged: (val) {
                              setState(() => _draggingReminderInterval = val);
                            },
                            onChangeEnd: (val) {
                              final rounded = val.round();
                              setState(() => _draggingReminderInterval = null);
                              context.read<ProtectionCubit>().setSocialReminderInterval(rounded);
                            },
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            child: Row(
                              children: [
                                _buildQuickIntervalChip(context, 5, settings.socialReminderIntervalMinutes),
                                const SizedBox(width: 8),
                                _buildQuickIntervalChip(context, 10, settings.socialReminderIntervalMinutes),
                                const SizedBox(width: 8),
                                _buildQuickIntervalChip(context, 15, settings.socialReminderIntervalMinutes),
                                const SizedBox(width: 8),
                                _buildQuickIntervalChip(context, 20, settings.socialReminderIntervalMinutes),
                                const SizedBox(width: 8),
                                _buildQuickIntervalChip(context, 30, settings.socialReminderIntervalMinutes),
                                const SizedBox(width: 8),
                                _buildQuickIntervalChip(context, 40, settings.socialReminderIntervalMinutes),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // -------------------------------------------------------------
              // 2. DISTRACTING & RESTRICTED APPS (تطبيقات الحماية والتركيز)
              // -------------------------------------------------------------
              _buildSectionTitle(
                'تطبيقات الحماية والتركيز',
                subtitle: 'حجب التطبيقات المختارة ومنع فتح مواقعها في المتصفح تلقائياً',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: settings.temptationApps.isNotEmpty
                        ? const Color(0xFFE53935).withValues(alpha: 0.25)
                        : Colors.transparent,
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
                          child: const Icon(Icons.gpp_good_rounded, color: Color(0xFFE53935), size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'التطبيقات المقيدة (${settings.temptationApps.length})',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'حجب التطبيقات التي تشتت تركيزك أو تضر بوقتك',
                                style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton.icon(
                          onPressed: () {
                            AddTemptationAppSheet.show(
                              context,
                              installedApps: state.installedApps,
                              onAdd: (app) {
                                context.read<ProtectionCubit>().addTemptationApp(app);
                              },
                            );
                          },
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text('إضافة تطبيق', style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE53935),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (settings.temptationApps.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            'لم تتم إضافة تطبيقات بعد • اضغط "إضافة تطبيق" لحجب التطبيقات التي تشتت وقتك',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      Column(
                        children: settings.temptationApps.map((app) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: app.isBlocked
                                    ? const Color(0xFFE53935).withValues(alpha: 0.3)
                                    : Colors.grey.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: (app.isBlocked ? const Color(0xFFE53935) : Colors.grey)
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    app.isBlocked ? Icons.block_rounded : Icons.lock_open_rounded,
                                    size: 18,
                                    color: app.isBlocked ? const Color(0xFFE53935) : Colors.grey,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              app.appName,
                                              style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE53935).withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              'تطبيق + كروم',
                                              style: GoogleFonts.rubik(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                                color: const Color(0xFFE53935),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'مواقع: ${app.associatedDomains.isEmpty ? 'نطاق التطبيق' : app.associatedDomains.join(', ')}',
                                        style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: app.isBlocked,
                                  activeThumbColor: const Color(0xFFE53935),
                                  onChanged: (newVal) async {
                                    if (!newVal) {
                                      final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                                        context,
                                        featureTitle: 'إلغاء حظر تطبيق "${app.appName}"',
                                      );
                                      if (confirmed && context.mounted) {
                                        context.read<ProtectionCubit>().toggleTemptationApp(app.packageName);
                                      }
                                    } else {
                                      context.read<ProtectionCubit>().toggleTemptationApp(app.packageName);
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.grey, size: 20),
                                  tooltip: 'حذف التطبيق من قائمة الفتن',
                                  onPressed: () async {
                                    final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                                      context,
                                      featureTitle: 'حذف تطبيق "${app.appName}" من قائمة الفتن المحظورة',
                                    );
                                    if (confirmed && context.mounted) {
                                      context.read<ProtectionCubit>().removeTemptationApp(app.packageName);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('تم حذف تطبيق "${app.appName}" من قائمة الفتن.'),
                                            backgroundColor: Colors.grey.shade800,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // -------------------------------------------------------------
              // 3. CUSTOM BLOCKED WEBSITES & LINKS (المواقع والروابط المخصصة)
              // -------------------------------------------------------------
              _buildSectionTitle(
                'المواقع والروابط المحظورة المخصصة',
                subtitle: 'أضف أي رابط أو موقع يستثيرك ليتم حجبه فوراً في متصفح كروم وكافة المتصفحات',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: settings.customWebsites.isNotEmpty
                        ? AppColors.accent.withValues(alpha: 0.25)
                        : Colors.transparent,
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
                            color: AppColors.accent.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.link_off_rounded, color: AppColors.accent, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'روابط ومواقع محظورة (${settings.customWebsites.length})',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'حجب كامل لأي رابط أو موقع ترغب في صده',
                                style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton.icon(
                          onPressed: () => _showAddWebsiteDialog(context),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text('إضافة رابط', style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (settings.customWebsites.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            'لا توجد روابط مخصصة بعد • اضغط "إضافة رابط" لحجب أي موقع أو صفحة',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: settings.customWebsites.map((site) {
                          return Chip(
                            avatar: const Icon(Icons.public_off_rounded, size: 14, color: AppColors.accent),
                            label: Text(site, style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            backgroundColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                            deleteIcon: const Icon(Icons.close_rounded, size: 15, color: Colors.grey),
                            onDeleted: () async {
                              final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                                context,
                                featureTitle: 'إلغاء حجب الموقع أو الرابط "$site"',
                              );
                              if (confirmed && context.mounted) {
                                context.read<ProtectionCubit>().removeCustomWebsite(site);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('تم إلغاء حجب "$site".'),
                                      backgroundColor: Colors.grey.shade800,
                                    ),
                                  );
                                }
                              }
                            },
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // -------------------------------------------------------------
              // 4. CUSTOM SEARCH KEYWORDS (قطع طرق اللف والدوران)
              // -------------------------------------------------------------
              _buildSectionTitle(
                'مصطلحات البحث وقطع طرق اللف والدوران',
                subtitle: 'حظر الكلمات والأسماء غير الصريحة التي قد يوسوس لك الشيطان للبحث عنها في المتصفح',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: settings.customKeywords.isNotEmpty
                        ? AppColors.goldBonus.withValues(alpha: 0.3)
                        : Colors.transparent,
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
                            color: AppColors.goldBonus.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.find_replace_rounded, color: AppColors.goldBonus, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'كلمات ومصطلحات البحث (${settings.customKeywords.length})',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'منع التحايل بالبحث غير المباشر',
                                style: GoogleFonts.rubik(fontSize: 10.5, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton.icon(
                          onPressed: () => _showAddKeywordDialog(context),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: Text('إضافة كلمة', style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.goldBonus,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            elevation: 0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (settings.customKeywords.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            'لا توجد كلمات بحث غير مباشرة مخصصة بعد • اضغط "إضافة كلمة" لقطع طرق اللف والدوران',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: settings.customKeywords.map((kw) {
                          return Chip(
                            avatar: const Icon(Icons.search_off_rounded, size: 14, color: AppColors.goldBonus),
                            label: Text(kw, style: GoogleFonts.rubik(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            backgroundColor: isDark ? AppColors.cardDark : AppColors.scaffoldLight,
                            deleteIcon: const Icon(Icons.close_rounded, size: 15, color: Colors.grey),
                            onDeleted: () async {
                              final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                                context,
                                featureTitle: 'إلغاء حظر كلمة البحث "$kw"',
                              );
                              if (confirmed && context.mounted) {
                                context.read<ProtectionCubit>().removeCustomKeyword(kw);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('تم إلغاء حظر كلمة البحث "$kw".'),
                                      backgroundColor: Colors.grey.shade800,
                                    ),
                                  );
                                }
                              }
                            },
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 4. PROTECTION PILLARS TOGGLES
              _buildSectionTitle('المحاور الأساسية للحماية'),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.language_rounded, color: AppColors.primary),
                      title: Text('حجب المواقع الضارة (التصفح الآمن DNS)', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('فلترة النطاقات غير اللائقة ومنع فتحها في المتصفحات', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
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
                    SwitchListTile(
                      secondary: const Icon(Icons.app_blocking_rounded, color: AppColors.primary),
                      title: Text('حظر تشغيل التطبيقات المشتتة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('إيقاف التطبيقات المختارة فوراً وإظهار شاشة التذكير', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      value: settings.isAppProtectionEnabled,
                      activeThumbColor: AppColors.accent,
                      onChanged: (val) async {
                        if (val) {
                          context.read<ProtectionCubit>().toggleAppProtection(true);
                        } else {
                          final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                            context,
                            featureTitle: 'حظر تشغيل التطبيقات المشتتة',
                          );
                          if (confirmed && context.mounted) {
                            context.read<ProtectionCubit>().toggleAppProtection(false);
                          }
                        }
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.find_in_page_rounded, color: AppColors.primary),
                      title: Text('فلترة كلمات البحث الآمن', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('رصد مصطلحات البحث غير المناسبة والمحتوى غير اللائق في المتصفحات', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      value: settings.isKeywordFilteringEnabled,
                      activeThumbColor: AppColors.accent,
                      onChanged: (val) async {
                        if (val) {
                          context.read<ProtectionCubit>().toggleKeywordFiltering(true);
                        } else {
                          final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                            context,
                            featureTitle: 'فلترة كلمات البحث الآمن',
                          );
                          if (confirmed && context.mounted) {
                            context.read<ProtectionCubit>().toggleKeywordFiltering(false);
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 5. APPS MANAGEMENT SHORTCUT
              _buildSectionTitle('إدارة التطبيقات والمدة'),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.apps_rounded, color: AppColors.accent),
                      title: Text('قائمة التطبيقات المحظورة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('${state.blockedAppsCount} تطبيق محظور حالياً • اضغط للتعديل', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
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
                      leading: const Icon(Icons.timer_outlined, color: AppColors.accent),
                      title: Text('مدة الحظر الافتراضية', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        settings.blockDurationMinutes == 0
                            ? 'حظر مستمر ودائم (موصى به)'
                            : '${settings.blockDurationMinutes} دقيقة',
                        style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () => _showDefaultDurationPicker(context, settings.blockDurationMinutes),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 6. DNS PROVIDER CONFIGURATION
              _buildSectionTitle('خادم الـ DNS العائلي المجاني'),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: RadioGroup<String>(
                  groupValue: settings.preferredDnsProvider,
                  onChanged: (val) {
                    if (val != null) context.read<ProtectionCubit>().setPreferredDns(val);
                  },
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        title: Text('Cloudflare Family (1.1.1.3)', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text('حجب فوري للمواقع غير اللائقة والبرمجيات الخبيثة (سريع ومجاني عالمياً)', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
                        value: 'cloudflare_family',
                        activeColor: AppColors.accent,
                      ),
                      const Divider(height: 1),
                      RadioListTile<String>(
                        title: Text('CleanBrowsing Family Filter', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text('تصفية عائلية صارمة للمحتوى غير المناسب وتفعيل البحث الآمن', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
                        value: 'cleanbrowsing_family',
                        activeColor: AppColors.accent,
                      ),
                      const Divider(height: 1),
                      RadioListTile<String>(
                        title: Text('AdGuard Family Protection', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5)),
                        subtitle: Text('حجب المواقع غير اللائقة والإعلانات الضارة وتفعيل البحث الآمن', style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey)),
                        value: 'adguard_family',
                        activeColor: AppColors.accent,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 7. TESTING & SYSTEM PERMISSIONS
              _buildSectionTitle('تجربة الحماية وصلاحيات الهاتف'),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.record_voice_over_rounded, color: AppColors.goldBonus),
                      title: Text('تجربة شاشة التذكير والاستعاذة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('اختبار التعرف الصوتي الحقيقي على الاستعاذة والذكر الآن', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.play_circle_fill_rounded, color: AppColors.goldBonus, size: 26),
                      onTap: () {
                        context.read<ProtectionCubit>().triggerTestReminder();
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.accessibility_new_rounded, color: AppColors.primary),
                      title: Text('إمكانية الوصول (Accessibility)', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('اضغط للتفعيل: لحظر التطبيقات فوراً ورصد كلمات البحث', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStatusPill(perms['accessibility'] == true),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
                        ],
                      ),
                      onTap: () => _showAccessibilityDialog(context, perms['accessibility'] == true),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.vpn_lock_rounded, color: AppColors.primary),
                      title: Text('إذن خدمة الـ VPN المحلي', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('اضغط للتفعيل: لتفعيل التصفح الآمن وحجب المواقع الضارة عبر DNS', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStatusPill(perms['vpnPrepared'] == true),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
                        ],
                      ),
                      onTap: () => _handleVpnPermissionTap(perms['vpnPrepared'] == true),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.mic_none_rounded, color: AppColors.primary),
                      title: Text('إذن الميكروفون للتحقق الصوتي', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('اضغط للتفعيل: للتحقق من نطق الاستعاذة دون تخزين أي تسجيل', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStatusPill(perms['microphone'] == true),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
                        ],
                      ),
                      onTap: () => _handleMicPermissionTap(perms['microphone'] == true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSpiritualHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF083B29),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD4AF37), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFD4AF37).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shield_rounded, color: Color(0xFFD4AF37), size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '﴿ قُل لِّلْمُؤْمِنِينَ يَغُضُّوا مِنْ أَبْصَارِهِمْ ﴾ 🌿',
                  style: GoogleFonts.amiri(
                    color: const Color(0xFFD4AF37),
                    fontSize: 16.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'حماية شاملة لوجه الله: حظر السوشيال ميديا أوقات الصلوات والأوراد، وحجب المواقع والتطبيقات غير اللائقة ومصطلحات البحث غير المناسبة.',
            style: GoogleFonts.rubik(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusPill(bool isGranted) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isGranted ? AppColors.accent.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        isGranted ? 'مفعّل' : 'مطلوب',
        style: GoogleFonts.rubik(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isGranted ? AppColors.accent : Colors.red,
        ),
      ),
    );
  }

  void _showAddWebsiteDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.add_link_rounded, color: AppColors.accent),
            const SizedBox(width: 8),
            Text('إضافة موقع أو رابط محظور', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'أدخل اسم الموقع أو النطاق لحجبه في المتصفح فوراً (مثل: x.com أو twitter.com أو رابط موقع معين):',
              style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'مثال: twitter.com أو xyz.com',
                hintStyle: GoogleFonts.rubik(fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                context.read<ProtectionCubit>().addCustomWebsite(text);
              }
              Navigator.pop(ctx);
            },
            child: Text('إضافة وحظر', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddKeywordDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.search_off_rounded, color: AppColors.goldBonus),
            const SizedBox(width: 8),
            Text('إضافة مصطلح بحث محظور', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'أدخل مصطلح بحث غير صريح أو اسم يستثيرك ليتم إيقاف البحث عنه في المتصفح وإظهار الاستعاذة فوراً:',
              style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'مثال: اسم حساب، شخص، أو مصطلح معين',
                hintStyle: GoogleFonts.rubik(fontSize: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.goldBonus,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                context.read<ProtectionCubit>().addCustomKeyword(text);
              }
              Navigator.pop(ctx);
            },
            child: Text('إضافة وحظر', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showDefaultDurationPicker(BuildContext context, int currentDuration) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('اختر مدة الحظر الافتراضية', style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('حظر مستمر ودائم (موصى به)'),
                trailing: currentDuration == 0 ? const Icon(Icons.check, color: AppColors.accent) : null,
                onTap: () {
                  context.read<ProtectionCubit>().setBlockDuration(0);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('حظر لمدة ساعتين (120 دقيقة)'),
                trailing: currentDuration == 120 ? const Icon(Icons.check, color: AppColors.accent) : null,
                onTap: () {
                  context.read<ProtectionCubit>().setBlockDuration(120);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                title: const Text('حظر لمدة 4 ساعات'),
                trailing: currentDuration == 240 ? const Icon(Icons.check, color: AppColors.accent) : null,
                onTap: () {
                  context.read<ProtectionCubit>().setBlockDuration(240);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickIntervalChip(BuildContext context, int minutes, int currentMinutes) {
    final isSelected = minutes == currentMinutes;
    return ChoiceChip(
      label: Text('$minutes د', style: GoogleFonts.rubik(fontSize: 11.5)),
      selected: isSelected,
      selectedColor: AppColors.accent,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimaryLight,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (val) {
        if (val) {
          setState(() => _draggingReminderInterval = null);
          context.read<ProtectionCubit>().setSocialReminderInterval(minutes);
        }
      },
    );
  }

  void _showAccessibilityDialog(BuildContext context, bool isAlreadyGranted) {
    if (isAlreadyGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خدمة إمكانية الوصول (Accessibility) مفعّلة بالفعل وتعمل بنجاح'),
          backgroundColor: AppColors.accent,
        ),
      );
      return;
    }

    showDialog(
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
                'إفصاح هام: خدمة إمكانية الوصول (AccessibilityService)',
                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'يستخدم تطبيق «وِرد» واجهة إمكانية الوصول (AccessibilityService API) محلياً على جهازك فقط لقراءة اسم التطبيق المفتوح حالياً ونص البحث في المتصفح بهدف حظر التطبيقات المشتتة والمواقع غير اللائقة التي تختارها بنفسك أثناء أوقات الصلاة والورد.\n\n• لا يتم جمع أو تخزين أو إرسال أي بيانات شخصية أو نصوص إلى أي خادم خارجي.\n• يمكنك إيقاف هذه الصلاحية في أي وقت من إعدادات الهاتف.',
                style: GoogleFonts.rubik(fontSize: 12.5, height: 1.45),
              ),
              const SizedBox(height: 14),
              _buildStepRow('1', 'اضغط «أوافق وأتابع للإعدادات» للانتقال لإعدادات الهاتف.'),
              _buildStepRow('2', 'اختر "التطبيقات المثبتة" (Installed apps).'),
              _buildStepRow('3', 'ابحث عن "وِرد (Werd)" وقم بتفعيل الخيار.'),
              _buildStepRow('4', 'ارجع للتطبيق وستجد الحالة أصبحت "مفعّل".'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('رفض', style: GoogleFonts.rubik(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              context.read<ProtectionCubit>().openAccessibilitySettings();
            },
            child: Text(
              'أوافق وأتابع للإعدادات',
              style: GoogleFonts.rubik(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepRow(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.rubik(fontSize: 12, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  void _handleVpnPermissionTap(bool isGranted) async {
    if (isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خدمة التصفح الآمن (VPN المحلي) مفعّلة وجاهزة لفلترة DNS العائلية'),
          backgroundColor: AppColors.accent,
        ),
      );
      return;
    }

    final granted = await context.read<ProtectionCubit>().requestVpnPermission();
    if (!mounted) return;
    if (granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تجهيز خدمة الـ VPN المحلي بنجاح'),
          backgroundColor: AppColors.accent,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى الضغط على "موافق" (OK) في نافذة النظام للموافقة على إعداد التصفح الآمن عبر الـ VPN المحلي.'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  void _handleMicPermissionTap(bool isGranted) async {
    if (isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('إذن الميكروفون مفعّل وجاهز للتحقق الصوتي من الاستعاذة والذكر'),
          backgroundColor: AppColors.accent,
        ),
      );
      return;
    }

    final granted = await context.read<ProtectionCubit>().requestMicrophonePermission();
    if (!mounted) return;
    if (granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم تفعيل إذن الميكروفون بنجاح للتحقق الصوتي'),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }
}
