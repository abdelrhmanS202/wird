import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/constants/asset_constants.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/services/ringtone_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../../auth/presentation/cubit/auth_state.dart';
import '../../prayer_times/data/models/azan_voices_catalog.dart';
import '../../prayer_times/presentation/cubit/prayer_times_cubit.dart';
import '../../prayer_times/presentation/cubit/prayer_times_state.dart';
import '../../adhkar/presentation/screens/general_dhikr_screen.dart';
import '../../prayer_times/presentation/screens/sunnah_reminders_screen.dart';
import '../../prayer_times/presentation/screens/prayer_location_screen.dart';
import '../../prayer_times/presentation/screens/prayer_sounds_screen.dart';
import '../../prayer_times/presentation/screens/prayer_alerts_status_screen.dart';
import '../../wird_manager/presentation/screens/wird_reminders_screen.dart';
import '../../prayer_times/services/notification_service.dart';
import '../../protection/presentation/cubit/protection_cubit.dart';
import '../../protection/presentation/cubit/protection_state.dart';
import '../../protection/presentation/screens/app_management_screen.dart';
import '../../protection/presentation/screens/protection_dashboard_screen.dart';
import '../../protection/presentation/screens/protection_settings_screen.dart';
import '../../quran/presentation/screens/quran_screen.dart';
import '../../quran/presentation/widgets/mushaf_bookmarks_sheet.dart';
import '../../../../core/di/injection_container.dart' as di;
import '../../../../core/services/offline_sync_service.dart';
import '../../wird_manager/presentation/cubit/wird_cubit.dart';
import '../widgets/permissions_onboarding_sheet.dart';
import '../widgets/ringtone_picker_sheet.dart';

class ProfileSettingsView extends StatelessWidget {
  const ProfileSettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.white;
    final brandFg = isDark ? AppColors.accent : AppColors.primary;
    final tr = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.translate('settings'), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message, style: GoogleFonts.rubik()),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          String name = 'مستخدم وِرد';
          String email = '';
          bool notifEnabled = true;
          bool soundEnabled = true;
          bool isGuest = true;

          if (state is Authenticated) {
            name = state.user.name;
            email = state.user.email;
            notifEnabled = state.user.notificationsEnabled;
            soundEnabled = state.user.soundEnabled;
            isGuest = state.user.id == 0 ||
                state.user.token == null ||
                state.user.token!.isEmpty;
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            children: [
              // 1. USER PROFILE CARD (With Edit Profile Option)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withValues(alpha: 0.25) : AppColors.primary.withValues(alpha: 0.05),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: isDark ? AppColors.cardDark : AppColors.primary.withValues(alpha: 0.1),
                      child: Icon(Icons.person, color: brandFg, size: 38),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: GoogleFonts.rubik(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            email,
                            style: GoogleFonts.rubik(
                              fontSize: 13,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isGuest)
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: AppColors.accent),
                        tooltip: tr.translate('edit_profile'),
                        onPressed: () => _showEditProfileDialog(context, name, email),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 1.5 PROMINENT PROTECTION SHIELD HERO CARD (الفتن)
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProtectionDashboardScreen()),
                  );
                },
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF132B20), const Color(0xFF1D3E2F)]
                          : [const Color(0xFFE6F4ED), const Color(0xFFD0ECDE)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: isDark ? 0.3 : 0.2),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: brandFg.withValues(alpha: isDark ? 0.2 : 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.shield_rounded,
                          color: brandFg,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'درع الحماية والتصفح الآمن',
                                    style: GoogleFonts.rubik(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                BlocBuilder<ProtectionCubit, ProtectionState>(
                                  builder: (context, pState) {
                                    final isActive =
                                        pState is ProtectionLoaded && pState.isOverallProtected;
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? const Color(0xFF10B981)
                                            : (isDark ? Colors.white24 : Colors.grey.shade500),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        isActive ? 'نشط' : 'متوقف',
                                        style: GoogleFonts.rubik(
                                          fontSize: 10,
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'حجب المواقع الضارة والمحتوى غير اللائق، وإحصائيات الحماية',
                              style: GoogleFonts.rubik(
                                fontSize: 11.5,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: brandFg,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 1.6 MUSHAF BOOKMARKS LOG CARD (سجل علامات المصحف للمستخدم والضيف)
              InkWell(
                onTap: () {
                  MushafBookmarksSheet.show(
                    context,
                    onSelectPage: (page) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuranScreen(initialPage: page),
                        ),
                      );
                    },
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.bookmarks_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'سجل علامات المصحف',
                              style: GoogleFonts.rubik(
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.textPrimaryDark : AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'عرض وإدارة علامات الحفظ والورد والانتقال المباشر للسورة والصفحة',
                              style: GoogleFonts.rubik(
                                fontSize: 11.5,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 2. PRAYER TIMES & AZAN (الأذان ومواقيت الصلاة)
              _buildSectionTitle(context, 'الأذان ومواقيت الصلاة', icon: Icons.mosque_rounded),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.location_on_rounded, color: AppColors.primary),
                      title: Text('الموقع الجغرافي للمواقيت', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
                        builder: (context, state) {
                          final service = context.read<PrayerTimesCubit>().service;
                          return Text(
                            service.savedFullAddress,
                            style: GoogleFonts.rubik(fontSize: 12),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PrayerLocationScreen()),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.volume_up_rounded, color: AppColors.primary),
                      title: Text('أصوات الأذان والفجر وتنبيه الاستعداد', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
                        builder: (context, state) {
                          final service = context.read<PrayerTimesCubit>().service;
                          final regularName = (service.customAzanPath != null && service.customAzanPath!.isNotEmpty)
                              ? (service.customAzanName ?? 'صوت مخصص')
                              : AzanVoicesCatalog.findVoiceById(service.savedAzanVoice).name;
                          final fajrName = (service.customFajrAzanPath != null && service.customFajrAzanPath!.isNotEmpty)
                              ? (service.customFajrAzanName ?? 'فجر مخصص')
                              : AzanVoicesCatalog.findVoiceById(service.savedFajrAzanVoice).name;
                          return Text(
                            'العادي: $regularName • الفجر: $fajrName',
                            style: GoogleFonts.rubik(fontSize: 11.5),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PrayerSoundsScreen()),
                      ),
                    ),
                    const Divider(height: 1),
                    BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
                      builder: (context, state) {
                        bool enableAzan = true;
                        bool enablePre = true;
                        if (state is PrayerTimesLoaded) {
                          enableAzan = state.enableAzan;
                          enablePre = state.enablePreAlert;
                        }
                        return ListTile(
                          leading: const Icon(Icons.notifications_active_rounded, color: AppColors.accent),
                          title: Text('حالة تنبيهات الصلاة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            'الأذان: ${enableAzan ? "مفعل" : "متوقف"} • التنبيه المسبق (15 د): ${enablePre ? "مفعل" : "متوقف"}',
                            style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PrayerAlertsStatusScreen()),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 2.5 GENERAL DHIKR REMINDERS (التذكير العام بالله)
              _buildSectionTitle(context, 'التذكير العام بالله (اذكر الله)', icon: Icons.favorite_rounded),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
                  title: Text('تذكير دوري بذكر الله', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    'حدد الفترة الزمنية، صيغة الذكر، وساعات الهدوء + رفع صوت مخصص',
                    style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GeneralDhikrScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(Icons.nights_stay_rounded, color: AppColors.primary),
                  title: Text('تنبيهات السنن والصيام والختمة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    'صيام الإثنين والخميس، الأيام البيض، السحور، ليلة الجمعة، وتأخر الورد',
                    style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SunnahRemindersScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 3. WIRD REMINDERS & FOCUS (تنبيهات الورد والتركيز)
              _buildSectionTitle(context, 'تنبيهات الورد والتركيز', icon: Icons.alarm_rounded),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                      title: Text(tr.translate('enable_notifications'), style: GoogleFonts.rubik()),
                      trailing: Switch(
                        value: notifEnabled,
                        activeThumbColor: AppColors.accent,
                        onChanged: (val) {
                          context.read<AuthCubit>().updateSettings(notificationsEnabled: val);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.volume_up_outlined, color: AppColors.primary),
                      title: Text(tr.translate('sound_effects'), style: GoogleFonts.rubik()),
                      trailing: Switch(
                        value: soundEnabled,
                        activeThumbColor: AppColors.accent,
                        onChanged: (val) {
                          context.read<AuthCubit>().updateSettings(soundEnabled: val);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.tune_rounded, color: AppColors.primary),
                      title: Text('إعدادات تنبيهات الأوراد والتركيز', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('حظر السوشيال ميديا وقت الورد، الورد الذكي، ومكتبة الأصوات المرفوعة', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WirdRemindersScreen()),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.music_note_rounded, color: AppColors.accent),
                      title: Text('صوت ورنات تنبيه الورد', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: FutureBuilder<RingtoneItem>(
                        future: RingtoneService.instance.getSelectedRingtone(),
                        builder: (context, snap) {
                          final title = snap.data?.title ?? 'نغمة الورد الهادئة 🌸';
                          return Text('الرنة الحالية: $title', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey));
                        },
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () async {
                        await RingtonePickerSheet.show(context);
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.ring_volume_rounded, color: AppColors.accent),
                      title: Text('تجربة رنين منبه الورد (بعد 10 ثوانٍ)', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('اضغط هنا، واقفل الأبليكيشن فوراً لتجربة رنين المنبه في الخلفية', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.play_arrow_rounded, color: AppColors.accent),
                      onTap: () async {
                        await NotificationService.instance.testAlarmInSeconds(seconds: 10);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم ضبط المنبه بعد 10 ثوانٍ! اقفل الأبليكيشن الآن أو ضع الهاتف في جيبك'),
                              backgroundColor: AppColors.primary,
                              duration: Duration(seconds: 4),
                            ),
                          );
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
                      title: Text('نظام الورد الذكي بعد الصلاة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '15 د إقامة + 20 د صلاة = تذكيرك بالورد فور فتح الهاتف',
                        style: GoogleFonts.rubik(fontSize: 12),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (notifEnabled ? AppColors.accent : Colors.grey).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          notifEnabled ? 'نشط' : 'متوقف',
                          style: GoogleFonts.rubik(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: notifEnabled ? AppColors.accent : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.block_rounded, color: AppColors.primary),
                      title: Text(tr.translate('focus_mode'), style: GoogleFonts.rubik()),
                      subtitle: Text(tr.translate('focus_mode_desc'), style: GoogleFonts.rubik(fontSize: 12)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WirdRemindersScreen()),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.timer_outlined, color: AppColors.primary),
                      title: Text(tr.translate('pre_alarm'), style: GoogleFonts.rubik()),
                      trailing: Text('10 ${tr.translate('minutes')}', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.accent),
                      title: Text('تجربة رسالة التذكير العائم', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('إظهار التنبيه العائم الآن لتجربة شكله وصوته', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.play_arrow_rounded, color: AppColors.accent),
                      onTap: () async {
                        await PermissionManagerService.instance.testSocialReminderMessage();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم إرسال رسالة التنبيه العائمة الآن'),
                              backgroundColor: AppColors.primary,
                              duration: Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 4. SAFE BROWSING & PROTECTION SHIELD (الحماية والتصفح الآمن)
              _buildSectionTitle(context, 'درع الحماية والتصفح الآمن', icon: Icons.shield_rounded, color: brandFg),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.shield_rounded, color: AppColors.accent),
                      title: Text('لوحة الحماية والإحصائيات', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('التصفح الآمن، إدارة التطبيقات، وإحصائيات الالتزام', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProtectionDashboardScreen()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.app_blocking_rounded, color: AppColors.primary),
                      title: Text('إدارة التطبيقات المحظورة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('قائمة التطبيقات الممنوعة وتحديد مدة الحظر', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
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
                      leading: const Icon(Icons.security_rounded, color: AppColors.primary),
                      title: Text('إعدادات درع الحماية الكاملة', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('التصفح الآمن، فلترة DNS، وحظر السوشيال ميديا وقت الصلاة والورد', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProtectionSettingsScreen()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary),
                      title: Text('صلاحيات الحماية والوِرد', style: GoogleFonts.rubik(fontWeight: FontWeight.w600)),
                      subtitle: Text('التحكم في أذونات الوصول، الظهور فوق التطبيقات، والتنبيهات', style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.accent),
                      onTap: () => PermissionsOnboardingSheet.showManually(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 5. APPEARANCE & LANGUAGE (المظهر واللغة)
              _buildSectionTitle(context, 'المظهر واللغة', icon: Icons.palette_outlined),
              const SizedBox(height: 8),
              Material(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    BlocBuilder<LocaleCubit, Locale>(
                      builder: (context, locale) {
                        return ListTile(
                          leading: const Icon(Icons.language_rounded, color: AppColors.primary),
                          title: Text(tr.translate('language'), style: GoogleFonts.rubik()),
                          subtitle: Text(
                            locale.languageCode == 'ar' ? 'العربية' : 'English',
                            style: GoogleFonts.rubik(color: AppColors.accent, fontWeight: FontWeight.bold),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildLangChip(
                                context,
                                code: 'ar',
                                label: 'عربي',
                                isSelected: locale.languageCode == 'ar',
                              ),
                              const SizedBox(width: 8),
                              _buildLangChip(
                                context,
                                code: 'en',
                                label: 'EN',
                                isSelected: locale.languageCode == 'en',
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    BlocBuilder<ThemeCubit, ThemeMode>(
                      builder: (context, themeMode) {
                        return Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildThemeSegment(
                                  context,
                                  label: 'الهاتف (System)',
                                  icon: Icons.phone_android_rounded,
                                  isSelected: themeMode == ThemeMode.system,
                                  onTap: () => context.read<ThemeCubit>().setTheme(ThemeMode.system),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildThemeSegment(
                                  context,
                                  label: 'فاتح',
                                  icon: Icons.light_mode_rounded,
                                  isSelected: themeMode == ThemeMode.light,
                                  onTap: () => context.read<ThemeCubit>().setTheme(ThemeMode.light),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildThemeSegment(
                                  context,
                                  label: 'داكن',
                                  icon: Icons.dark_mode_rounded,
                                  isSelected: themeMode == ThemeMode.dark,
                                  onTap: () => context.read<ThemeCubit>().setTheme(ThemeMode.dark),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 6. CLOUD SYNC & BACKUP
              _buildSectionTitle(context, tr.translate('cloud_sync'), icon: Icons.cloud_sync_outlined),
              const SizedBox(height: 8),
              _SyncButtonSection(cardBg: cardBg),
              const SizedBox(height: 22),

              // 7. APP INFO & SUPPORT
              _buildSectionTitle(context, tr.translate('app_version'), icon: Icons.info_outline_rounded),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.15),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(AssetConstants.logo, fit: BoxFit.contain),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text('تطبيق وِرد', style: GoogleFonts.rubik(fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text('زادُك اليومي من القرآن والحديث والذكر', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.share_outlined, color: AppColors.primary),
                      title: Text(tr.translate('share_app'), style: GoogleFonts.rubik()),
                      onTap: () async {
                        await Clipboard.setData(
                          const ClipboardData(text: ApiEndpoints.webBaseUrl),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ رابط مشاركة التطبيق: https://wird.ordrna.com')),
                          );
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                      title: Text(tr.translate('privacy_policy'), style: GoogleFonts.rubik()),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 16, color: Colors.grey),
                      onTap: () => _openExternalUrl(context, ApiEndpoints.privacyPolicyUrl),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.description_outlined, color: AppColors.primary),
                      title: Text(tr.translate('terms_of_use'), style: GoogleFonts.rubik()),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 16, color: Colors.grey),
                      onTap: () => _openExternalUrl(context, ApiEndpoints.termsOfUseUrl),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.support_agent_rounded, color: AppColors.primary),
                      title: Text(tr.translate('contact_support'), style: GoogleFonts.rubik()),
                      subtitle: Text(ApiEndpoints.supportEmail, style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey)),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 16, color: Colors.grey),
                      onTap: () => _openExternalUrl(context, 'mailto:${ApiEndpoints.supportEmail}'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
                      title: Text(tr.translate('app_version'), style: GoogleFonts.rubik()),
                      trailing: Text('v1.0.0', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),

              // 8. ACCOUNT ACTIONS (Guest vs Authenticated)
              if (isGuest) ...[
                ElevatedButton.icon(
                  onPressed: () => context.read<AuthCubit>().logout(),
                  icon: const Icon(Icons.login_rounded, color: Colors.white),
                  label: Text(
                    tr.translate('guest_sign_in'),
                    style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ] else ...[
                ElevatedButton.icon(
                  onPressed: () => context.read<AuthCubit>().logout(),
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  label: Text(tr.translate('logout'), style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 14),

                // 9. DELETE ACCOUNT BUTTON (App Store / Play Store Requirement)
                Center(
                  child: TextButton.icon(
                    onPressed: () => _confirmDeleteAccount(context, tr),
                    icon: Icon(Icons.delete_forever_outlined, color: Colors.red.shade400, size: 18),
                    label: Text(
                      tr.translate('delete_account'),
                      style: GoogleFonts.rubik(color: Colors.red.shade400, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openExternalUrl(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الرابط: $url')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الرابط: $url')),
        );
      }
    }
  }

  Widget _buildSectionTitle(BuildContext context, String title, {IconData? icon, Color? color}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor = color ?? (isDark ? AppColors.accent : AppColors.primary);
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: effectiveColor),
          const SizedBox(width: 6),
        ],
        Text(
          title,
          style: GoogleFonts.rubik(fontSize: 14.5, fontWeight: FontWeight.bold, color: effectiveColor),
        ),
      ],
    );
  }

  Widget _buildLangChip(BuildContext context, {required String code, required String label, required bool isSelected}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = isDark ? AppColors.accent : AppColors.primary;
    final selectedFg = isDark ? AppColors.scaffoldDark : Colors.white;
    final unselectedFg = isDark ? AppColors.accent : AppColors.primary;
    return GestureDetector(
      onTap: () => context.read<LocaleCubit>().changeLocale(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : Colors.grey.withValues(alpha: isDark ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: GoogleFonts.rubik(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? selectedFg : unselectedFg,
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSegment(BuildContext context, {
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = isDark ? AppColors.accent : AppColors.primary;
    final selectedFg = isDark ? AppColors.scaffoldDark : Colors.white;
    final unselectedFg = isDark ? AppColors.accent : AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : Colors.grey.withValues(alpha: isDark ? 0.16 : 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: isSelected ? selectedFg : unselectedFg),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.rubik(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? selectedFg : unselectedFg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, String currentName, String currentEmail) {
    final nameCtrl = TextEditingController(text: currentName);
    final emailCtrl = TextEditingController(text: currentEmail);
    final passwordCtrl = TextEditingController();
    final tr = AppLocalizations.of(context);
    final authCubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(tr.translate('edit_profile'), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: tr.translate('name'),
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: tr.translate('email'),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'كلمة المرور الحالية (مطلوبة عند تغيير البريد)',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.translate('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              final newEmail = emailCtrl.text.trim();
              final currentPassword = passwordCtrl.text;
              if (newName.isNotEmpty && newEmail.isNotEmpty) {
                Navigator.pop(ctx);
                final ok = await authCubit.updateProfile(
                  newName,
                  newEmail,
                  currentPassword: currentPassword.isNotEmpty ? currentPassword : null,
                );
                if (ok) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('تم تحديث البيانات بنجاح'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                }
              }
            },
            child: Text(tr.translate('save_changes')),
          ),
        ],
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      emailCtrl.dispose();
      passwordCtrl.dispose();
    });
  }

  void _confirmDeleteAccount(BuildContext context, AppLocalizations tr) {
    final passwordCtrl = TextEditingController();
    final authCubit = context.read<AuthCubit>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(tr.translate('delete_account'), style: GoogleFonts.rubik(color: AppColors.error, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr.translate('delete_confirm'), style: GoogleFonts.rubik(fontSize: 14)),
            const SizedBox(height: 14),
            TextField(
              controller: passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'كلمة المرور الحالية (للحسابات بالبريد)',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr.translate('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final currentPassword = passwordCtrl.text;
              Navigator.pop(ctx);
              authCubit.deleteAccount(
                currentPassword: currentPassword.isNotEmpty ? currentPassword : null,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text(tr.translate('delete_account')),
          ),
        ],
      ),
    ).whenComplete(() {
      passwordCtrl.dispose();
    });
  }
}

class _SyncButtonSection extends StatefulWidget {
  final Color cardBg;
  const _SyncButtonSection({required this.cardBg});

  @override
  State<_SyncButtonSection> createState() => _SyncButtonSectionState();
}

class _SyncButtonSectionState extends State<_SyncButtonSection> {
  bool _isSyncing = false;
  String _lastSyncText = 'اضغط للمزامنة مع السيرفر';

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    final authState = context.read<AuthCubit>().state;
    final isAuthenticatedUser = authState is Authenticated &&
        authState.user.id > 0 &&
        (authState.user.token?.isNotEmpty ?? false);
    if (!isAuthenticatedUser) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('سجّل الدخول بحسابك لتفعيل المزامنة السحابية'),
          backgroundColor: Colors.blueGrey,
        ),
      );
      return;
    }

    setState(() => _isSyncing = true);

    try {
      final syncService = di.sl<OfflineSyncService>();
      final success = await syncService.syncPendingData();
      if (!mounted) return;

      context.read<WirdCubit>().loadWirds();
      final now = DateTime.now();
      final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
      setState(() {
        _lastSyncText = 'آخر مزامنة: اليوم $timeStr';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'تمت المزامنة وحفظ التغييرات في السيرفر بنجاح'
                : 'أنت في وضع عدم الاتصال (Offline) • تم حفظ التغييرات محلياً وسيتم رفعها تلقائياً فور توفر الإنترنت',
          ),
          backgroundColor: success ? AppColors.success : Colors.blueGrey,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر الاتصال بالسيرفر • التغييرات محفوظة على هاتفك بأمان'),
          backgroundColor: Colors.blueGrey,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: widget.cardBg,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(Icons.cloud_sync_rounded, color: isDark ? AppColors.accent : AppColors.primary),
        title: Text(tr.translate('cloud_sync'), style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
        subtitle: Text(_lastSyncText, style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
        trailing: ElevatedButton(
          onPressed: _isSyncing ? null : _handleSync,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _isSyncing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(tr.translate('sync_now'), style: GoogleFonts.rubik(fontSize: 12, color: Colors.white)),
        ),
      ),
    );
  }
}
