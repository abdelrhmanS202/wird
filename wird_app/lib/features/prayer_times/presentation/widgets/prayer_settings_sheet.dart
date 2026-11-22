import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/azan_voices_catalog.dart';
import '../../data/models/egypt_locations.dart';
import '../cubit/prayer_times_cubit.dart';
import '../cubit/prayer_times_state.dart';

class PrayerSettingsSheet extends StatefulWidget {
  const PrayerSettingsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const PrayerSettingsSheet(),
    );
  }

  @override
  State<PrayerSettingsSheet> createState() => _PrayerSettingsSheetState();
}

class _PrayerSettingsSheetState extends State<PrayerSettingsSheet> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _playingId;

  bool _useGps = false;
  String _selectedGov = 'الشرقية';
  String _selectedCity = 'العاشر من رمضان';
  int _selectedMethod = 5;
  String _selectedVoice = 'makkah';
  String _selectedPreSound = 'takbeer_gentle';
  bool _isLocatingGps = false;
  String _currentFullAddress = '';

  final List<Map<String, dynamic>> _methods = const [
    {'id': 5, 'name': 'الهيئة المصرية العامة للمساحة (مصر)'},
    {'id': 4, 'name': 'جامعة أم القرى (مكة المكرمة)'},
    {'id': 3, 'name': 'رابطة العالم الإسلامي'},
    {'id': 1, 'name': 'جامعة العلوم الإسلامية بكراتشي'},
    {'id': 2, 'name': 'الجمعية الإسلامية لأمريكا الشمالية (ISNA)'},
  ];

  @override
  void initState() {
    super.initState();
    final service = context.read<PrayerTimesCubit>().service;
    _useGps = service.useGps;
    _selectedCity = service.savedCity;
    _selectedMethod = service.savedMethod;
    _selectedVoice = service.savedAzanVoice;
    _selectedPreSound = service.savedPreSound;
    _currentFullAddress = service.savedFullAddress;

    // Detect initial governorate from saved city
    for (final gov in EgyptLocations.governorates) {
      if (gov.cities.any((c) => c.name == _selectedCity)) {
        _selectedGov = gov.name;
        break;
      }
    }

    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPreview(String id, String? audioUrl) async {
    if (audioUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('نغمة النظام الافتراضية تعمل مع نغمات إشعارات الهاتف المعتادة'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_playingId == id) {
      await _audioPlayer.stop();
      if (mounted) setState(() => _playingId = null);
    } else {
      await _audioPlayer.stop();
      if (mounted) setState(() => _playingId = id);
      try {
        await _audioPlayer.play(UrlSource(audioUrl));
      } catch (_) {
        if (mounted) {
          setState(() => _playingId = null);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر تشغيل المعاينة الصوتية، يرجى التحقق من الاتصال')),
          );
        }
      }
    }
  }

  Future<void> _refreshGpsLocation() async {
    setState(() => _isLocatingGps = true);
    final cubit = context.read<PrayerTimesCubit>();
    await cubit.updateCityAndCountry(
      city: 'موقعي الحالي',
      country: 'مصر',
      method: _selectedMethod,
      useGps: true,
    );
    if (mounted) {
      final service = cubit.service;
      setState(() {
        _isLocatingGps = false;
        _useGps = true;
        _selectedCity = service.savedCity;
        _currentFullAddress = service.savedFullAddress;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحديد موقعك بدقة: $_selectedCity ✨'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  void _saveAndApply() {
    _audioPlayer.stop();
    final cubit = context.read<PrayerTimesCubit>();
    cubit.updateAzanVoice(_selectedVoice);
    cubit.updatePreSound(_selectedPreSound);

    if (_useGps) {
      cubit.updateCityAndCountry(
        city: _selectedCity.isNotEmpty ? _selectedCity : 'موقعي الحالي',
        country: 'مصر',
        method: _selectedMethod,
        useGps: true,
        fullAddress: _currentFullAddress,
      );
    } else {
      final gov = EgyptLocations.governorates.firstWhere(
        (g) => g.name == _selectedGov,
        orElse: () => EgyptLocations.governorates.first,
      );
      final cityLoc = gov.cities.firstWhere(
        (c) => c.name == _selectedCity,
        orElse: () => gov.cities.first,
      );

      final full = 'جمهورية مصر العربية • $_selectedGov • ${cityLoc.name} (${cityLoc.latitude.toStringAsFixed(3)}° N, ${cityLoc.longitude.toStringAsFixed(3)}° E)';

      cubit.updateCityAndCountry(
        city: cityLoc.name,
        country: _selectedGov.contains('السعودية') ? 'السعودية' : 'مصر',
        latitude: cityLoc.latitude,
        longitude: cityLoc.longitude,
        method: _selectedMethod,
        useGps: false,
        fullAddress: full,
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : const Color(0xFFF3ECE0);

    final currentGov = EgyptLocations.governorates.firstWhere(
      (g) => g.name == _selectedGov,
      orElse: () => EgyptLocations.governorates.first,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
          const SizedBox(height: 14),

          Text(
            'منظومة مواقيت الصلاة والأذان 🕌',
            textAlign: TextAlign.center,
            style: GoogleFonts.rubik(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. LOCATION SECTION & TRANSPARENT ADDRESS CARD
                  Text(
                    'تحديد الموقع الجغرافي والعنوان',
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),

                  // Mode Toggle
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('تحديد تلقائي (GPS)')),
                            selected: _useGps,
                            selectedColor: AppColors.primary,
                            labelStyle: GoogleFonts.rubik(
                              color: _useGps ? Colors.white : (isDark ? Colors.white70 : AppColors.primary),
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                            onSelected: (val) {
                              setState(() => _useGps = true);
                              _refreshGpsLocation();
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(child: Text('اختيار يدوي')),
                            selected: !_useGps,
                            selectedColor: AppColors.primary,
                            labelStyle: GoogleFonts.rubik(
                              color: !_useGps ? Colors.white : (isDark ? Colors.white70 : AppColors.primary),
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                            onSelected: (val) => setState(() => _useGps = false),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // MANUAL PICKER OR GPS REFRESH
                  if (!_useGps) ...[
                    Row(
                      children: [
                        // Governorate Dropdown
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedGov,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
                                items: EgyptLocations.governorates.map((g) {
                                  return DropdownMenuItem(
                                    value: g.name,
                                    child: Text(g.name, style: GoogleFonts.rubik(fontSize: 13)),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _selectedGov = val;
                                      final g = EgyptLocations.governorates.firstWhere((x) => x.name == val);
                                      _selectedCity = g.cities.first.name;
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // City Dropdown
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: currentGov.cities.any((c) => c.name == _selectedCity)
                                    ? _selectedCity
                                    : currentGov.cities.first.name,
                                isExpanded: true,
                                icon: const Icon(Icons.location_city_rounded, color: AppColors.accent, size: 18),
                                items: currentGov.cities.map((c) {
                                  return DropdownMenuItem(
                                    value: c.name,
                                    child: Text(
                                      c.name,
                                      style: GoogleFonts.rubik(fontSize: 13, fontWeight: FontWeight.bold),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedCity = val);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    // GPS ACTIVE REFRESH BUTTON
                    OutlinedButton.icon(
                      onPressed: _isLocatingGps ? null : _refreshGpsLocation,
                      icon: _isLocatingGps
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                            )
                          : const Icon(Icons.my_location_rounded, size: 18),
                      label: Text(
                        _isLocatingGps ? 'جاري تحديد موقعك الفعلي...' : 'إعادة تحديد الإحداثيات بالـ GPS الآن',
                        style: GoogleFonts.rubik(fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // TRANSPARENT ADDRESS FEEDBACK CARD (Requested by user)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.pin_drop_rounded, color: AppColors.accent, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'العنوان والموقع المعتمد للمواقيت:',
                                style: GoogleFonts.rubik(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _useGps
                                    ? (_currentFullAddress.isNotEmpty
                                        ? _currentFullAddress
                                        : 'جمهورية مصر العربية • الشرقية • العاشر من رمضان (GPS تلقائي)')
                                    : 'جمهورية مصر العربية • $_selectedGov • $_selectedCity',
                                style: GoogleFonts.rubik(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _useGps
                                    ? 'تم الاستعلام عبر القمر الصناعي وإحداثيات الموقع بدقة'
                                    : 'إحداثيات فلكية معتمدة ومحسوبة بالثواني',
                                style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 2. AZAN SOUND SELECTION & LIVE PREVIEW AUDIO (Requested by user)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'صوت المؤذن (أذان الصلاة)',
                        style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
                      ),
                      if (_playingId != null)
                        Text(
                          'جاري الاستماع 🔊',
                          style: GoogleFonts.rubik(fontSize: 11.5, color: AppColors.accent, fontWeight: FontWeight.bold),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: AzanVoicesCatalog.voices.map((voice) {
                        final isSelected = _selectedVoice == voice.id;
                        final isPlayingThis = _playingId == voice.id;

                        return ListTile(
                          dense: true,
                          leading: Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isSelected ? AppColors.accent : Colors.grey,
                            size: 20,
                          ),
                          title: Text(
                            voice.name,
                            style: GoogleFonts.rubik(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? AppColors.primary : null,
                            ),
                          ),
                          subtitle: Text(
                            '${voice.reciter} • ${voice.location}',
                            style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              isPlayingThis ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                              color: isPlayingThis ? AppColors.error : AppColors.primary,
                              size: 28,
                            ),
                            tooltip: isPlayingThis ? 'إيقاف الاستماع' : 'استمع لصوت المؤذن',
                            onPressed: () => _togglePlayPreview(voice.id, voice.audioUrl),
                          ),
                          onTap: () {
                            setState(() => _selectedVoice = voice.id);
                            // Also play preview when tapped
                            _togglePlayPreview(voice.id, voice.audioUrl);
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. PRE-PRAYER REMINDER SOUNDS (Requested by user)
                  Text(
                    'صوت تنبيه الاستعداد قبل الصلاة (15 دقيقة)',
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'تنبيه هادئ وموقر قبل دخول الوقت للوضوء والتأهب للمسجد',
                    style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: AzanVoicesCatalog.prePrayerSounds.map((sound) {
                        final isSelected = _selectedPreSound == sound.id;
                        final isPlayingThis = _playingId == sound.id;

                        return ListTile(
                          dense: true,
                          leading: Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            color: isSelected ? AppColors.accent : Colors.grey,
                            size: 20,
                          ),
                          title: Text(
                            sound.name,
                            style: GoogleFonts.rubik(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? AppColors.primary : null,
                            ),
                          ),
                          subtitle: Text(
                            sound.description,
                            style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                          ),
                          trailing: sound.audioUrl != null
                              ? IconButton(
                                  icon: Icon(
                                    isPlayingThis ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                                    color: isPlayingThis ? AppColors.error : AppColors.primary,
                                    size: 24,
                                  ),
                                  tooltip: isPlayingThis ? 'إيقاف' : 'استماع للنغمة',
                                  onPressed: () => _togglePlayPreview(sound.id, sound.audioUrl),
                                )
                              : null,
                          onTap: () {
                            setState(() => _selectedPreSound = sound.id);
                            if (sound.audioUrl != null) {
                              _togglePlayPreview(sound.id, sound.audioUrl);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 4. CALCULATION METHOD
                  Text(
                    'طريقة الحساب الفلكية',
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedMethod,
                        isExpanded: true,
                        items: _methods.map((m) {
                          return DropdownMenuItem<int>(
                            value: m['id'] as int,
                            child: Text(
                              m['name'] as String,
                              style: GoogleFonts.rubik(fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedMethod = val);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 5. QUICK TOGGLES
                  Text(
                    'تفعيل الأذان والتنبيه المسبق',
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  BlocBuilder<PrayerTimesCubit, PrayerTimesState>(
                    builder: (context, state) {
                      bool enableAzan = true;
                      bool enablePre = true;
                      if (state is PrayerTimesLoaded) {
                        enableAzan = state.enableAzan;
                        enablePre = state.enablePreAlert;
                      }

                      return Container(
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: Text(
                                'صوت الأذان عند دخول الوقت',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                'تشغيل صوت المؤذن كاملاً عند دخول وقت الفريضة',
                                style: GoogleFonts.rubik(fontSize: 11.5),
                              ),
                              value: enableAzan,
                              activeThumbColor: AppColors.accent,
                              onChanged: (_) => context.read<PrayerTimesCubit>().toggleAzan(),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: Text(
                                'تنبيه الاستعداد قبل الصلاة (15 دقيقة)',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                'تنبيه مبكر للتأهب والوضوء قبل الأذان بربع ساعة',
                                style: GoogleFonts.rubik(fontSize: 11.5),
                              ),
                              value: enablePre,
                              activeThumbColor: AppColors.accent,
                              onChanged: (_) => context.read<PrayerTimesCubit>().togglePreAlert(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          // Save and apply button
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _saveAndApply,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(
                'حفظ وتطبيق الإعدادات',
                style: GoogleFonts.rubik(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
