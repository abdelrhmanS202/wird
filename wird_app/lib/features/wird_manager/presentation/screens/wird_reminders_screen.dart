import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/custom_audio_library_card.dart';
import '../../../prayer_times/services/notification_service.dart';
import '../../../protection/presentation/cubit/protection_cubit.dart';
import '../../../protection/presentation/cubit/protection_state.dart';
import '../../../protection/presentation/widgets/spiritual_deactivation_challenge_dialog.dart';

class WirdRemindersScreen extends StatefulWidget {
  const WirdRemindersScreen({super.key});

  @override
  State<WirdRemindersScreen> createState() => _WirdRemindersScreenState();
}

class _WirdRemindersScreenState extends State<WirdRemindersScreen> {
  static const String _kWirdCustomPath = 'wird_custom_sound_path';
  static const String _kWirdCustomName = 'wird_custom_sound_name';
  static const String _kPostPrayerWird = 'post_prayer_wird_enabled';

  String? _customPath;
  String? _customName;
  bool _postPrayerWird = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _customPath = prefs.getString(_kWirdCustomPath);
      _customName = prefs.getString(_kWirdCustomName);
      _postPrayerWird = prefs.getBool(_kPostPrayerWird) ?? true;
    });
  }

  Future<void> _saveCustomSound(String path, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kWirdCustomPath, path);
    await prefs.setString(_kWirdCustomName, name);
    await PermissionManagerService.instance.saveWirdCustomSoundPath(path);
    if (mounted) {
      setState(() {
        _customPath = path;
        _customName = name;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('reminders_title'),
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildCard(
            cardBg: cardBg,
            title: context.tr('reminders_alarms_card'),
            icon: Icons.alarm_rounded,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('reminders_smart_title'), style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                subtitle: Text(context.tr('reminders_smart_sub'), style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                value: _postPrayerWird,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                inactiveThumbColor: Colors.grey.shade400,
                inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                onChanged: (v) async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool(_kPostPrayerWird, v);
                  if (mounted) setState(() => _postPrayerWird = v);
                },
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  final testTitle = context.tr('reminders_test_wird_title');
                  final snackText = context.tr('reminders_test_snack');
                  await NotificationService.instance.testAlarmInSeconds(
                    seconds: 10,
                    wirdTitle: testTitle,
                    wirdType: 'study',
                    customSoundPath: _customPath,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(snackText),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.notifications_active_rounded, size: 18),
                label: Text(context.tr('reminders_test_btn'), style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  foregroundColor: AppColors.primary,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // حظر السوشيال ميديا وقت الورد (مفصول عن قسم الفتن)
          BlocBuilder<ProtectionCubit, ProtectionState>(
            builder: (context, protState) {
              final protCubit = context.read<ProtectionCubit>();
              final blockDuringWird = protState is ProtectionLoaded ? protState.settings.blockSocialDuringWird : true;
              return _buildCard(
                cardBg: cardBg,
                title: context.tr('reminders_focus_card'),
                icon: Icons.phonelink_lock_rounded,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(context.tr('reminders_block_social_title'), style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      context.tr('reminders_block_social_sub'),
                      style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                    ),
                    value: blockDuringWird,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    inactiveThumbColor: Colors.grey.shade400,
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                    onChanged: (val) async {
                      if (!val && blockDuringWird) {
                        final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                          context,
                          featureTitle: context.tr('reminders_block_social_title'),
                        );
                        if (!confirmed || !mounted) return;
                      }
                      await protCubit.toggleBlockSocialDuringWird(val);
                    },
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // صوت تنبيه الورد المخصص ومكتبة الأصوات المرفوعة
          _buildCard(
            cardBg: cardBg,
            title: context.tr('reminders_custom_sound_card'),
            icon: Icons.library_music_rounded,
            children: [
              if (_customName != null && _customName!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '${context.tr('reminders_selected_sound')} $_customName',
                    style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                  ),
                ),
              CustomAudioLibraryCard(
                category: 'wird',
                selectedPath: _customPath,
                onSelected: (item) => _saveCustomSound(item.localPath, item.name),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required Color cardBg,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}
