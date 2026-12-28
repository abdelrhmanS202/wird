import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../protection/presentation/cubit/protection_cubit.dart';
import '../../../protection/presentation/cubit/protection_state.dart';
import '../../../protection/presentation/screens/app_management_screen.dart';
import '../../../protection/presentation/widgets/spiritual_deactivation_challenge_dialog.dart';
import '../cubit/prayer_times_cubit.dart';
import '../cubit/prayer_times_state.dart';

class PrayerAlertsStatusScreen extends StatefulWidget {
  const PrayerAlertsStatusScreen({super.key});

  @override
  State<PrayerAlertsStatusScreen> createState() => _PrayerAlertsStatusScreenState();
}

class _PrayerAlertsStatusScreenState extends State<PrayerAlertsStatusScreen> {
  static const String _prefBlockTiming = 'prayer_block_timing'; // 'at_azan' | 'before_azan'
  static const String _prefBlockPreMinutes = 'prayer_block_pre_minutes';
  static const String _prefBlockScope = 'prayer_block_scope'; // 'social_all' | 'custom_apps'

  late int _selectedMethod;
  int _preAlertMinutes = 15;
  String _blockTiming = 'at_azan';
  int _blockPreMinutes = 10;
  String _blockScope = 'social_all';

  final List<Map<String, dynamic>> _methods = const [
    {'id': 5, 'name': 'الهيئة المصرية العامة للمساحة (مصر)'},
    {'id': 4, 'name': 'جامعة أم القرى (مكة المكرمة)'},
    {'id': 3, 'name': 'رابطة العالم الإسلامي'},
    {'id': 1, 'name': 'جامعة العلوم الإسلامية بكراتشي'},
    {'id': 2, 'name': 'الجمعية الإسلامية لأمريكا الشمالية (ISNA)'},
  ];

  static const Map<String, String> _prayerLabels = {
    'fajr': 'الفجر',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };

  @override
  void initState() {
    super.initState();
    _selectedMethod = context.read<PrayerTimesCubit>().service.savedMethod;
    _loadBlockPrefs();
  }

  Future<void> _loadBlockPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _preAlertMinutes = prefs.getInt('pre_alert_minutes') ?? 15;
      _blockTiming = prefs.getString(_prefBlockTiming) ?? 'at_azan';
      _blockPreMinutes = prefs.getInt(_prefBlockPreMinutes) ?? 10;
      _blockScope = prefs.getString(_prefBlockScope) ?? 'social_all';
    });
  }

  Future<void> _saveBlockPref(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is String) {
      await prefs.setString(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'حالة تنبيهات الصلاة',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
        buildWhen: (prev, curr) {
          if (prev is PrayerTimesLoaded && curr is PrayerTimesLoaded) {
            return prev.enableAzan != curr.enableAzan ||
                prev.enablePreAlert != curr.enablePreAlert ||
                prev.enabledAzanPrayers != curr.enabledAzanPrayers ||
                prev.timings != curr.timings;
          }
          return true;
        },
        builder: (context, prayerState) {
          final cubit = context.read<PrayerTimesCubit>();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // 1. سويتشات التنبيه والأذان
              _buildCard(
                cardBg: cardBg,
                title: 'إعدادات التنبيه والأذان',
                icon: Icons.notifications_active_rounded,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('تفعيل الأذان التلقائي', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text('تشغيل صوت الأذان عند دخول وقت كل صلاة', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                    value: cubit.service.isAzanEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    inactiveThumbColor: Colors.grey.shade400,
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                    onChanged: (_) => cubit.toggleAzan(),
                  ),
                  if (cubit.service.isAzanEnabled) ...[
                    const SizedBox(height: 8),
                    Text(
                      'الصلوات المفعّل لها الأذان',
                      style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اختر الصلوات التي يعمل بها صوت الأذان تلقائياً',
                      style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _prayerLabels.entries.map((entry) {
                        final isSelected = prayerState is PrayerTimesLoaded
                            ? (prayerState.enabledAzanPrayers[entry.key] ?? true)
                            : cubit.service.isAzanEnabledForPrayer(entry.key);
                        return _buildPillChip(
                          label: entry.value,
                          selected: isSelected,
                          icon: isSelected ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                          onTap: () async {
                            await cubit.togglePrayerAzan(entry.key);
                            if (mounted) setState(() {});
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('التنبيه قبل الأذان', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text('تذكير للاستعداد قبل دخول وقت الصلاة', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                    value: cubit.service.isPreAlertEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    inactiveThumbColor: Colors.grey.shade400,
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                    onChanged: (_) => cubit.togglePreAlert(),
                  ),
                  if (cubit.service.isPreAlertEnabled) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [5, 10, 15, 20, 30].map((m) {
                        return _buildPillChip(
                          label: '$m د',
                          selected: _preAlertMinutes == m,
                          onTap: () async {
                            await cubit.updatePreAlertMinutes(m);
                            if (mounted) setState(() => _preAlertMinutes = m);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('الرنين في الوضع الصامت', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text('الافتراضي احترام صامت ومستوى صوت الهاتف (فعّله فقط إذا أردت الرنين في الصامت)', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                    value: cubit.service.isRingOnSilentEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    inactiveThumbColor: Colors.grey.shade400,
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                    onChanged: (v) async {
                      await cubit.updateBehaviorSettings(
                        ringOnSilent: v,
                        flipToSilence: cubit.service.isFlipToSilenceEnabled,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('قلب الهاتف لكتم الأذان', style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: Text('كتم صوت الأذان فوراً عند قلب الهاتف لأسفل', style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey)),
                    value: cubit.service.isFlipToSilenceEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    inactiveThumbColor: Colors.grey.shade400,
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                    onChanged: (v) async {
                      await cubit.updateBehaviorSettings(
                        ringOnSilent: cubit.service.isRingOnSilentEnabled,
                        flipToSilence: v,
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. طريقة الحساب الفلكية
              _buildCard(
                cardBg: cardBg,
                title: 'طريقة الحساب الفلكية',
                icon: Icons.calculate_rounded,
                children: [
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    initialValue: _methods.any((m) => m['id'] == _selectedMethod) ? _selectedMethod : 5,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Theme.of(context).brightness == Brightness.dark
                          ? Colors.white.withValues(alpha: 0.06)
                          : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: _methods
                        .map((m) => DropdownMenuItem<int>(
                              value: m['id'] as int,
                              child: Text(m['name'] as String, style: GoogleFonts.rubik(fontSize: 13)),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() => _selectedMethod = val);
                      cubit.updateCityAndCountry(
                        city: cubit.service.savedCity,
                        country: cubit.service.savedCountry,
                        method: val,
                        useGps: cubit.service.useGps,
                        fullAddress: cubit.service.savedFullAddress,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. حظر التطبيقات وقت الصلاة
              BlocBuilder<ProtectionCubit, ProtectionState>(
                builder: (context, protState) {
                  final protCubit = context.read<ProtectionCubit>();
                  final isBlockEnabled = protState is ProtectionLoaded ? protState.settings.blockSocialDuringPrayer : true;
                  final rawDuration = protState is ProtectionLoaded ? protState.settings.prayerBlockDurationMinutes : 15;
                  final blockDuration = rawDuration < 5 ? 5 : rawDuration;

                  return _buildCard(
                    cardBg: cardBg,
                    title: 'حظر التطبيقات وقت الصلاة',
                    icon: Icons.phonelink_lock_rounded,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'تفعيل حظر التطبيقات وقت الأذان',
                          style: GoogleFonts.rubik(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'يمنع فتح التطبيقات الملهية وقت الصلاة (يتطلب الاستماع للقرآن دقيقة عند الإيقاف)',
                          style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                        ),
                        value: isBlockEnabled,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.primary,
                        inactiveThumbColor: Colors.grey.shade400,
                        inactiveTrackColor: Colors.grey.withValues(alpha: 0.25),
                        onChanged: (val) async {
                          if (!val && isBlockEnabled) {
                            final confirmed = await SpiritualDeactivationChallengeDialog.verify(
                              context,
                              featureTitle: 'حظر التطبيقات وقت الصلاة',
                            );
                            if (!confirmed || !mounted) return;
                          }
                          await protCubit.toggleBlockSocialDuringPrayer(val);
                        },
                      ),
                      if (isBlockEnabled) ...[
                        const Divider(height: 16),
                        Text(
                          'توقيت بدء الحظر',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildPillChip(
                                label: 'أثناء الأذان',
                                selected: _blockTiming == 'at_azan',
                                onTap: () {
                                  setState(() => _blockTiming = 'at_azan');
                                  _saveBlockPref(_prefBlockTiming, 'at_azan');
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildPillChip(
                                label: 'قبل الأذان أيضاً',
                                selected: _blockTiming == 'before_azan',
                                onTap: () {
                                  setState(() => _blockTiming = 'before_azan');
                                  _saveBlockPref(_prefBlockTiming, 'before_azan');
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_blockTiming == 'before_azan') ...[
                          const SizedBox(height: 8),
                          Text(
                            'يبدأ الحظر قبل الأذان بـ:',
                            style: GoogleFonts.rubik(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [5, 10, 15, 20, 30].map((m) {
                              return _buildPillChip(
                                label: '$m د',
                                selected: _blockPreMinutes == m,
                                onTap: () {
                                  setState(() => _blockPreMinutes = m);
                                  _saveBlockPref(_prefBlockPreMinutes, m);
                                },
                              );
                            }).toList(),
                          ),
                        ],
                        const Divider(height: 16),
                        Text(
                          'التطبيقات المحظورة',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _buildPillChip(
                                label: 'السوشيال ميديا عموماً',
                                selected: _blockScope == 'social_all',
                                onTap: () {
                                  setState(() => _blockScope = 'social_all');
                                  _saveBlockPref(_prefBlockScope, 'social_all');
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildPillChip(
                                label: 'تطبيقات محددة',
                                selected: _blockScope == 'custom_apps',
                                onTap: () {
                                  setState(() => _blockScope = 'custom_apps');
                                  _saveBlockPref(_prefBlockScope, 'custom_apps');
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_blockScope == 'custom_apps') ...[
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AppManagementScreen()),
                              );
                            },
                            icon: const Icon(Icons.apps_rounded, size: 18),
                            label: Text('تحديد التطبيقات المحظورة', style: GoogleFonts.rubik(fontSize: 12.5, fontWeight: FontWeight.w600)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                              foregroundColor: AppColors.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                        const Divider(height: 16),
                        Text(
                          'مدة الحظر بعد الأذان (الحد الأدنى 5 دقائق)',
                          style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [5, 10, 15, 20, 30].map((m) {
                            return _buildPillChip(
                              label: '$m دقائق',
                              selected: blockDuration == m,
                              onTap: () => protCubit.setPrayerBlockDuration(m),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPillChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contentColor = selected ? Colors.white : (isDark ? Colors.white70 : Colors.black87);
    return Material(
      color: selected
          ? AppColors.primary
          : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: icon != null
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: contentColor),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.rubik(
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                        color: contentColor,
                      ),
                    ),
                  ],
                )
              : Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    color: contentColor,
                  ),
                ),
        ),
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
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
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
