import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/azan_voices_catalog.dart';
import '../../data/models/egypt_locations.dart';
import '../../data/services/prayer_sound_cache_service.dart';
import '../../services/notification_service.dart';
import '../cubit/prayer_times_cubit.dart';
import '../cubit/prayer_times_state.dart';

class PrayerSettingsSheet extends StatefulWidget {
  final bool soundsOnly;
  const PrayerSettingsSheet({super.key, this.soundsOnly = false});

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
  StreamSubscription<void>? _audioCompleteSub;
  String? _playingId;

  bool _useGps = false;
  String _selectedGov = 'الشرقية';
  String _selectedCity = 'العاشر من رمضان';
  int _selectedMethod = 5;
  String _selectedVoice = 'naqshbandi';
  String _selectedPreSound = 'takbeer_gentle';
  String? _customAzanPath;
  String? _customAzanName;
  String? _customPrePath;
  String? _customPreName;
  bool _ringOnSilent = false;
  bool _flipToSilence = true;
  bool _useFajrSpecialAzan = true;
  String _selectedFajrVoice = 'naqshbandi';
  String _selectedFajrPreSound = 'fajr_dedicated';
  bool _azanTabIsFajr = false;
  bool _preTabIsFajr = false;
  String? _customFajrAzanPath;
  String? _customFajrAzanName;
  String? _customFajrPrePath;
  String? _customFajrPreName;
  String _voiceCategoryFilter = 'all';
  bool _isLocatingGps = false;
  bool _isTestingAzan = false;
  bool _isTestingPre = false;
  String _currentFullAddress = '';
  final Set<String> _cachedVoiceKeys = {};
  final Set<String> _downloadingVoiceKeys = {};

  static const MethodChannel _permChannel = MethodChannel('com.wird.app/system_permissions');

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
    _customAzanPath = service.customAzanPath;
    _customAzanName = service.customAzanName;
    _customPrePath = service.customPreSoundPath;
    _customPreName = service.customPreSoundName;
    _ringOnSilent = service.isRingOnSilentEnabled;
    _flipToSilence = service.isFlipToSilenceEnabled;
    _useFajrSpecialAzan = service.isFajrSpecialAzanEnabled;
    _selectedFajrVoice = service.savedFajrAzanVoice;
    _selectedFajrPreSound = service.savedFajrPreSound;
    _customFajrAzanPath = service.customFajrAzanPath;
    _customFajrAzanName = service.customFajrAzanName;
    _customFajrPrePath = service.customFajrPreSoundPath;
    _customFajrPreName = service.customFajrPreSoundName;
    _currentFullAddress = service.savedFullAddress;

    // Detect initial governorate from saved city
    for (final gov in EgyptLocations.governorates) {
      if (gov.cities.any((c) => c.name == _selectedCity)) {
        _selectedGov = gov.name;
        break;
      }
    }

    _audioCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
    _refreshCachedVoices();
  }

  Future<void> _refreshCachedVoices() async {
    final cached = <String>{};
    for (final voice in AzanVoicesCatalog.voices) {
      if (await PrayerSoundCacheService.instance.isVoiceCached(voice, isFajr: false)) {
        cached.add(voice.id);
      }
      if (await PrayerSoundCacheService.instance.isVoiceCached(voice, isFajr: true)) {
        cached.add('fajr_${voice.id}');
      }
    }
    if (mounted) {
      setState(() {
        _cachedVoiceKeys
          ..clear()
          ..addAll(cached);
      });
    }
  }

  Future<void> _downloadVoiceForOffline(AzanVoiceItem voice, bool isFajr) async {
    final key = isFajr ? 'fajr_${voice.id}' : voice.id;
    if (_downloadingVoiceKeys.contains(key)) return;
    setState(() => _downloadingVoiceKeys.add(key));
    final ok = await PrayerSoundCacheService.instance.downloadVoice(voice, isFajr: isFajr);
    if (!mounted) return;
    setState(() {
      _downloadingVoiceKeys.remove(key);
      if (ok) {
        _cachedVoiceKeys.add(key);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم تنزيل "${voice.name}" وسيعمل أوفلاين بدون إنترنت ✓'
              : 'تعذر تنزيل الصوت، تأكد من اتصال الإنترنت',
        ),
        backgroundColor: ok ? AppColors.primary : AppColors.error,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _audioCompleteSub?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPreview(
    String id, {
    String? audioUrl,
    String? assetPath,
    String? localFilePath,
    bool isSystemDefault = false,
  }) async {
    if (_playingId == id) {
      await _audioPlayer.stop();
      try {
        await _permChannel.invokeMethod('stopPrePrayerPreview');
      } catch (_) {}
      if (mounted) setState(() => _playingId = null);
      return;
    }

    await _audioPlayer.stop();
    try {
      await _permChannel.invokeMethod('stopPrePrayerPreview');
    } catch (_) {}

    if (id == 'prayer_name_voice') {
      if (mounted) setState(() => _playingId = id);
      try {
        await _permChannel.invokeMethod('previewPrePrayerVoice', {
          'prayerKey': _preTabIsFajr ? 'fajr' : 'dhuhr',
          'prayerName': _preTabIsFajr ? 'الفجر' : 'الظهر',
        });
      } catch (_) {}
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && _playingId == id) setState(() => _playingId = null);
      });
      return;
    }

    if (id == 'fajr_dedicated') {
      if (mounted) setState(() => _playingId = id);
      try {
        await _permChannel.invokeMethod('previewFajrPreAlert', {
          'fallbackRaw': 'fagr',
        });
      } catch (_) {}
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && _playingId == id) setState(() => _playingId = null);
      });
      return;
    }

    if (isSystemDefault) {
      try {
        await _permChannel.invokeMethod('playSystemAlarmPreview');
      } catch (_) {}
      if (mounted) setState(() => _playingId = null);
      return;
    }

    if (mounted) setState(() => _playingId = id);
    try {
      if (localFilePath != null && localFilePath.isNotEmpty) {
        await _audioPlayer.play(DeviceFileSource(localFilePath));
        return;
      }
      if (audioUrl != null && audioUrl.isNotEmpty) {
        try {
          await _audioPlayer.play(UrlSource(Uri.encodeFull(audioUrl)));
          return;
        } catch (_) {
          if (assetPath != null && assetPath.isNotEmpty) {
            await _audioPlayer.play(AssetSource(assetPath));
            return;
          }
          rethrow;
        }
      }
      if (assetPath != null && assetPath.isNotEmpty) {
        await _audioPlayer.play(AssetSource(assetPath));
        return;
      }
      if (mounted) setState(() => _playingId = null);
    } catch (_) {
      if (mounted) {
        setState(() => _playingId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تشغيل المعاينة الصوتية، يرجى التحقق من الملف أو الاتصال')),
        );
      }
    }
  }

  Future<void> _pickCustomAudio({required bool isPreSound, bool isFajr = false}) async {
    final cubit = context.read<PrayerTimesCubit>();
    await _audioPlayer.stop();
    if (!mounted) return;
    setState(() => _playingId = null);

    try {
      final slot = isPreSound
          ? (isFajr ? 'fajr_pre' : 'pre')
          : (isFajr ? 'fajr_azan' : 'azan');
      final picked = await PermissionManagerService.instance.pickCustomAudioFile(
        slot,
      );
      if (!mounted) return;
      if (picked == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لم يتم اختيار ملف صوتي'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      setState(() {
        if (isPreSound && isFajr) {
          _customFajrPrePath = picked['path'];
          _customFajrPreName = picked['name'];
        } else if (isPreSound) {
          _customPrePath = picked['path'];
          _customPreName = picked['name'];
        } else if (isFajr) {
          _customFajrAzanPath = picked['path'];
          _customFajrAzanName = picked['name'];
          _useFajrSpecialAzan = true;
        } else {
          _customAzanPath = picked['path'];
          _customAzanName = picked['name'];
        }
      });

      if (isPreSound && isFajr) {
        unawaited(
          cubit.service.saveCustomFajrPreSound(path: picked['path'], name: picked['name']).then(
            (_) => NotificationService.instance.syncPrayerSoundConfigs(prayerService: cubit.service),
          ),
        );
      } else if (isPreSound) {
        unawaited(cubit.updateCustomPreSound(path: picked['path'], name: picked['name']));
      } else if (isFajr) {
        unawaited(
          cubit.service.saveCustomFajrAzan(path: picked['path'], name: picked['name']).then((_) async {
            await cubit.service.saveFajrSpecialAzanEnabled(true);
            await NotificationService.instance.syncPrayerSoundConfigs(prayerService: cubit.service);
          }),
        );
      } else {
        unawaited(cubit.updateCustomAzan(path: picked['path'], name: picked['name']));
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم اختيار الصوت المخصص: ${picked['name']} ✨'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر فتح منتقي الملفات الصوتية، تأكد من الصلاحيات'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _testNativeAudio({required bool isPreAlert}) async {
    final cubit = context.read<PrayerTimesCubit>();
    await _audioPlayer.stop();
    if (!mounted) return;
    setState(() {
      _playingId = null;
      if (isPreAlert) {
        _isTestingPre = true;
      } else {
        _isTestingAzan = true;
      }
    });

    try {
      await _persistAudioAndBehaviorPrefs(cubit);

      final isFajrTest = isPreAlert ? _preTabIsFajr : _azanTabIsFajr;
      final resolution = isPreAlert
          ? (isFajrTest
              ? await PrayerSoundCacheService.instance.resolveFajrPreSound(
                  cubit.service,
                  downloadIfMissing: true,
                  timeout: const Duration(seconds: 4),
                )
              : await PrayerSoundCacheService.instance.resolvePreSound(
                  cubit.service,
                  downloadIfMissing: true,
                  timeout: const Duration(seconds: 4),
                ))
          : (isFajrTest
              ? await PrayerSoundCacheService.instance.resolveFajrAzanSound(
                  cubit.service,
                  downloadIfMissing: true,
                  timeout: const Duration(seconds: 4),
                )
              : await PrayerSoundCacheService.instance.resolveAzanSound(
                  cubit.service,
                  downloadIfMissing: true,
                  timeout: const Duration(seconds: 4),
                ));

      await PermissionManagerService.instance.testPrayerAudio(
        isPreAlert: isPreAlert,
        soundPath: resolution.filePath,
        fallbackRaw: resolution.fallbackRawName,
        soundMode: resolution.soundMode,
        ringOnSilent: _ringOnSilent,
        flipToSilence: _flipToSilence,
        prayerKey: isFajrTest ? 'fajr' : null,
        prayerName: isFajrTest ? 'الفجر' : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isPreAlert
                  ? 'تم تشغيل تنبيه قبل الصلاة! اقلب الهاتف لأسفل لتجربة كتمه فوراً 🔕'
                  : 'تم تشغيل الأذان! سيعمل حتى في الوضع الصامت، واقلب الهاتف لأسفل لكتمه 🔕',
            ),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تعذر تشغيل صوت التجربة، يرجى إعادة المحاولة'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          if (isPreAlert) {
            _isTestingPre = false;
          } else {
            _isTestingAzan = false;
          }
        });
      }
    }
  }

  Future<void> _persistAudioAndBehaviorPrefs(PrayerTimesCubit cubit) async {
    final service = cubit.service;
    await service.saveAzanVoice(_selectedVoice);
    await service.savePreSound(_selectedPreSound);
    await service.saveCustomAzan(path: _customAzanPath, name: _customAzanName);
    await service.saveCustomPreSound(path: _customPrePath, name: _customPreName);
    await service.saveRingOnSilentEnabled(_ringOnSilent);
    await service.saveFlipToSilenceEnabled(_flipToSilence);
    await service.saveFajrSpecialAzanEnabled(_useFajrSpecialAzan);
    await service.saveFajrAzanVoice(_selectedFajrVoice);
    await service.saveFajrPreSound(_selectedFajrPreSound);
    await service.saveCustomFajrAzan(path: _customFajrAzanPath, name: _customFajrAzanName);
    await service.saveCustomFajrPreSound(path: _customFajrPrePath, name: _customFajrPreName);
    // Sync per-user Adhan & Pre-Adhan preferences to backend
    service.syncSettingsToBackend();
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

  Future<void> _saveAndApply() async {
    await _audioPlayer.stop();
    if (!mounted) return;
    final cubit = context.read<PrayerTimesCubit>();
    await _persistAudioAndBehaviorPrefs(cubit);

    if (_useGps) {
      await cubit.updateCityAndCountry(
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

      await cubit.updateCityAndCountry(
        city: cityLoc.name,
        country: _selectedGov.contains('السعودية') ? 'السعودية' : 'مصر',
        latitude: cityLoc.latitude,
        longitude: cityLoc.longitude,
        method: _selectedMethod,
        useGps: false,
        fullAddress: full,
      );
    }
    if (mounted) Navigator.pop(context);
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
      constraints: widget.soundsOnly
          ? null
          : BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.92,
            ),
      padding: EdgeInsets.fromLTRB(20, widget.soundsOnly ? 8 : 14, 20, 24),
      decoration: widget.soundsOnly
          ? null
          : BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.soundsOnly) ...[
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
          ],

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.soundsOnly) ...[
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
                  ],

                  // 2. AZAN SOUND SELECTION & LIVE PREVIEW AUDIO
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'صوت المؤذن (${AzanVoicesCatalog.voices.length} صوت)',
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
                  _buildModeTogglePair(
                    leftLabel: 'الأذان العادي',
                    rightLabel: 'أذان الفجر',
                    isRightSelected: _azanTabIsFajr,
                    onChanged: (isFajr) => setState(() {
                      _azanTabIsFajr = isFajr;
                      if (isFajr && _voiceCategoryFilter == 'world') {
                        _voiceCategoryFilter = 'all';
                      }
                    }),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in [
                          const {'id': 'all', 'label': 'الكل'},
                          const {'id': 'egypt', 'label': 'قراء مصر'},
                          const {'id': 'haramain', 'label': 'الحرمين والخليج'},
                          if (!_azanTabIsFajr) const {'id': 'world', 'label': 'الأقصى والعالم'},
                        ])
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: ChoiceChip(
                              label: Text(
                                cat['label']!,
                                style: GoogleFonts.rubik(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  color: _voiceCategoryFilter == cat['id']
                                      ? Colors.white
                                      : (isDark ? Colors.white70 : AppColors.primary),
                                ),
                              ),
                              selected: _voiceCategoryFilter == cat['id'],
                              selectedColor: AppColors.primary,
                              backgroundColor: cardBg,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setState(() => _voiceCategoryFilter = cat['id']!),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 280),
                          child: Builder(
                            builder: (context) {
                              final baseVoices = _azanTabIsFajr
                                  ? AzanVoicesCatalog.voices.where((v) => v.hasDedicatedFajr)
                                  : AzanVoicesCatalog.voices;
                              final effectiveFilter =
                                  (_azanTabIsFajr && _voiceCategoryFilter == 'world') ? 'all' : _voiceCategoryFilter;
                              final filteredVoices = effectiveFilter == 'all'
                                  ? baseVoices.toList()
                                  : baseVoices
                                      .where((v) =>
                                          v.category == effectiveFilter ||
                                          (!_azanTabIsFajr && v.category == 'offline'))
                                      .toList();
                              return ListView.builder(
                                shrinkWrap: true,
                                itemCount: filteredVoices.length,
                                itemBuilder: (ctx, idx) {
                                  final voice = filteredVoices[idx];
                                  final activeCustomPath = _azanTabIsFajr ? _customFajrAzanPath : _customAzanPath;
                                  final activeVoiceId = _azanTabIsFajr ? _selectedFajrVoice : _selectedVoice;
                                  final isSelected = activeCustomPath == null && activeVoiceId == voice.id;
                                  final previewKey = _azanTabIsFajr ? 'fajr_${voice.id}' : voice.id;
                                  final previewUrl = _azanTabIsFajr ? (voice.fajrAudioUrl ?? voice.audioUrl) : voice.audioUrl;
                                  final isPlayingThis = _playingId == previewKey;

                                  return ListTile(
                                    dense: true,
                                    leading: Icon(
                                      isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                      color: isSelected ? AppColors.accent : Colors.grey,
                                      size: 20,
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            voice.name,
                                            style: GoogleFonts.rubik(
                                              fontSize: 13,
                                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                              color: isSelected ? AppColors.primary : null,
                                            ),
                                          ),
                                        ),
                                        if (_azanTabIsFajr && voice.hasDedicatedFajr)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.accent.withValues(alpha: 0.16),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '🌙 فجر',
                                              style: GoogleFonts.rubik(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.accent,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    subtitle: Text(
                                      '${voice.reciter} • ${voice.location}',
                                      style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (previewUrl == null || previewUrl.isEmpty)
                                          Tooltip(
                                            message: 'مدمج أوفلاين بدون إنترنت',
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 6),
                                              child: Icon(
                                                Icons.offline_pin_rounded,
                                                color: AppColors.primary,
                                                size: 20,
                                              ),
                                            ),
                                          )
                                        else ...[
                                          if (_downloadingVoiceKeys.contains(previewKey))
                                            const Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 8),
                                              child: SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: CircularProgressIndicator(strokeWidth: 2),
                                              ),
                                            )
                                          else if (_cachedVoiceKeys.contains(previewKey))
                                            Tooltip(
                                              message: 'متاح أوفلاين بدون إنترنت',
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                                child: Icon(
                                                  Icons.offline_pin_rounded,
                                                  color: AppColors.primary,
                                                  size: 20,
                                                ),
                                              ),
                                            )
                                          else
                                            IconButton(
                                              icon: const Icon(
                                                Icons.download_for_offline_outlined,
                                                color: Colors.grey,
                                                size: 22,
                                              ),
                                              tooltip: 'تنزيل للتشغيل أوفلاين',
                                              onPressed: () => _downloadVoiceForOffline(voice, _azanTabIsFajr),
                                            ),
                                        ],
                                        IconButton(
                                          icon: Icon(
                                            isPlayingThis ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                                            color: isPlayingThis ? AppColors.error : AppColors.primary,
                                            size: 28,
                                          ),
                                          tooltip: isPlayingThis ? 'إيقاف الاستماع' : 'استمع لصوت المؤذن',
                                          onPressed: () => _togglePlayPreview(
                                            previewKey,
                                            audioUrl: previewUrl,
                                            assetPath: voice.assetPath,
                                          ),
                                        ),
                                      ],
                                    ),
                                    onTap: () {
                                      setState(() {
                                        if (_azanTabIsFajr) {
                                          _selectedFajrVoice = voice.id;
                                          _customFajrAzanPath = null;
                                          _customFajrAzanName = null;
                                          _useFajrSpecialAzan = true;
                                        } else {
                                          _selectedVoice = voice.id;
                                          _customAzanPath = null;
                                          _customAzanName = null;
                                        }
                                      });
                                      _togglePlayPreview(
                                        previewKey,
                                        audioUrl: previewUrl,
                                        assetPath: voice.assetPath,
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                        const Divider(height: 1),
                        Builder(
                          builder: (context) {
                            final activePath = _azanTabIsFajr ? _customFajrAzanPath : _customAzanPath;
                            final activeName = _azanTabIsFajr ? _customFajrAzanName : _customAzanName;
                            final customKey = _azanTabIsFajr ? 'custom_fajr_azan' : 'custom_azan';
                            return ListTile(
                              dense: true,
                              leading: Icon(
                                activePath != null ? Icons.check_circle_rounded : Icons.audio_file_rounded,
                                color: activePath != null ? AppColors.accent : AppColors.primary,
                                size: 22,
                              ),
                              title: Text(
                                activePath != null
                                    ? 'صوت مخصص: ${activeName ?? "ملف من الهاتف"}'
                                    : (_azanTabIsFajr
                                        ? 'رفع صوت أذان فجر مخصص من الهاتف'
                                        : 'اختيار صوت أذان مخصص من الهاتف'),
                                style: GoogleFonts.rubik(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: activePath != null ? AppColors.primary : null,
                                ),
                              ),
                              subtitle: Text(
                                activePath != null
                                    ? 'اضغط لتغيير الملف الصوتي المخصص'
                                    : 'اختر أي ملف MP3 أو صوت أذان محفوظ على جهازك',
                                style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                              ),
                              trailing: activePath != null
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            _playingId == customKey
                                                ? Icons.stop_circle_rounded
                                                : Icons.play_circle_fill_rounded,
                                            color: _playingId == customKey ? AppColors.error : AppColors.primary,
                                            size: 26,
                                          ),
                                          onPressed: () => _togglePlayPreview(
                                            customKey,
                                            localFilePath: activePath,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close_rounded, color: Colors.grey, size: 20),
                                          onPressed: () => setState(() {
                                            if (_azanTabIsFajr) {
                                              _customFajrAzanPath = null;
                                              _customFajrAzanName = null;
                                            } else {
                                              _customAzanPath = null;
                                              _customAzanName = null;
                                            }
                                          }),
                                        ),
                                      ],
                                    )
                                  : const Icon(Icons.upload_file_rounded, color: AppColors.accent, size: 22),
                              onTap: () => _pickCustomAudio(isPreSound: false, isFajr: _azanTabIsFajr),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 3. PRE-PRAYER REMINDER SOUNDS
                  Text(
                    'صوت تنبيه الاستعداد قبل الصلاة (15 دقيقة)',
                    style: GoogleFonts.rubik(fontWeight: FontWeight.bold, color: AppColors.accent, fontSize: 13.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'التكبيرة أو التنبيه المخصص قبل دخول الوقت للوضوء والتأهب للمسجد',
                    style: GoogleFonts.rubik(fontSize: 11.5, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  _buildModeTogglePair(
                    leftLabel: 'تنبيه الصلوات',
                    rightLabel: 'تنبيه الفجر',
                    isRightSelected: _preTabIsFajr,
                    onChanged: (isFajr) => setState(() => _preTabIsFajr = isFajr),
                    isDark: isDark,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        ...AzanVoicesCatalog.prePrayerSounds
                            .where((s) => _preTabIsFajr ? s.supportsFajr : !s.isFajrOnly)
                            .map((sound) {
                          final activeCustomPre = _preTabIsFajr ? _customFajrPrePath : _customPrePath;
                          final activePreId = _preTabIsFajr ? _selectedFajrPreSound : _selectedPreSound;
                          final isSelected = activeCustomPre == null && activePreId == sound.id;
                          final isPlayingThis = _playingId == sound.id;
                          final isSystem = sound.rawName == 'system';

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
                            trailing: IconButton(
                              icon: Icon(
                                isPlayingThis ? Icons.stop_circle_rounded : Icons.volume_up_rounded,
                                color: isPlayingThis ? AppColors.error : AppColors.primary,
                                size: 24,
                              ),
                              tooltip: isPlayingThis ? 'إيقاف' : 'استماع للنغمة',
                              onPressed: () => _togglePlayPreview(
                                sound.id,
                                audioUrl: sound.audioUrl,
                                assetPath: sound.assetPath,
                                isSystemDefault: isSystem,
                              ),
                            ),
                            onTap: () {
                              setState(() {
                                if (_preTabIsFajr) {
                                  _selectedFajrPreSound = sound.id;
                                  _customFajrPrePath = null;
                                  _customFajrPreName = null;
                                } else {
                                  _selectedPreSound = sound.id;
                                  _customPrePath = null;
                                  _customPreName = null;
                                }
                              });
                              _togglePlayPreview(
                                sound.id,
                                audioUrl: sound.audioUrl,
                                assetPath: sound.assetPath,
                                isSystemDefault: isSystem,
                              );
                            },
                          );
                        }),
                        const Divider(height: 1),
                        Builder(
                          builder: (context) {
                            final activePath = _preTabIsFajr ? _customFajrPrePath : _customPrePath;
                            final activeName = _preTabIsFajr ? _customFajrPreName : _customPreName;
                            final customKey = _preTabIsFajr ? 'custom_fajr_pre' : 'custom_pre';
                            return ListTile(
                              dense: true,
                              leading: Icon(
                                activePath != null ? Icons.check_circle_rounded : Icons.audio_file_rounded,
                                color: activePath != null ? AppColors.accent : AppColors.primary,
                                size: 22,
                              ),
                              title: Text(
                                activePath != null
                                    ? 'تنبيه مخصص: ${activeName ?? "ملف من الهاتف"}'
                                    : (_preTabIsFajr
                                        ? 'رفع ملف تنبيه فجر مخصص من الهاتف'
                                        : 'اختيار تكبيرة أو صوت مخصص من الهاتف'),
                                style: GoogleFonts.rubik(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: activePath != null ? AppColors.primary : null,
                                ),
                              ),
                              subtitle: Text(
                                activePath != null
                                    ? 'اضغط لتغيير الملف الصوتي المخصص'
                                    : 'اختر تكبيرة أو أي ملف صوتي محفوظ على جهازك',
                                style: GoogleFonts.rubik(fontSize: 11, color: Colors.grey),
                              ),
                              trailing: activePath != null
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            _playingId == customKey
                                                ? Icons.stop_circle_rounded
                                                : Icons.volume_up_rounded,
                                            color: _playingId == customKey ? AppColors.error : AppColors.primary,
                                            size: 24,
                                          ),
                                          onPressed: () => _togglePlayPreview(
                                            customKey,
                                            localFilePath: activePath,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close_rounded, color: Colors.grey, size: 20),
                                          onPressed: () => setState(() {
                                            if (_preTabIsFajr) {
                                              _customFajrPrePath = null;
                                              _customFajrPreName = null;
                                            } else {
                                              _customPrePath = null;
                                              _customPreName = null;
                                            }
                                          }),
                                        ),
                                      ],
                                    )
                                  : const Icon(Icons.upload_file_rounded, color: AppColors.accent, size: 22),
                              onTap: () => _pickCustomAudio(isPreSound: true, isFajr: _preTabIsFajr),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Native Test Bar for Azan & Pre-Prayer (tests Silent bypass & Flip-to-Silence!)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isTestingAzan ? null : () => _testNativeAudio(isPreAlert: false),
                          icon: _isTestingAzan
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                )
                              : const Icon(Icons.mosque_rounded, size: 17),
                          label: Text(
                            _isTestingAzan ? 'جاري التشغيل...' : 'تجربة الأذان الآن',
                            style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isTestingPre ? null : () => _testNativeAudio(isPreAlert: true),
                          icon: _isTestingPre
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                                )
                              : const Icon(Icons.notifications_active_rounded, size: 17),
                          label: Text(
                            _isTestingPre ? 'جاري التشغيل...' : 'تجربة التكبيرة',
                            style: GoogleFonts.rubik(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            side: const BorderSide(color: AppColors.accent),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'إيقاف الصوت',
                        onPressed: () => PermissionManagerService.instance.stopPrayerAudio(),
                        icon: const Icon(Icons.stop_circle_rounded, color: AppColors.error, size: 28),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (!widget.soundsOnly) ...[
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

                  // 5. QUICK TOGGLES & SILENT / FLIP BEHAVIOR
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

                      return Material(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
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
                            const Divider(height: 1),
                            SwitchListTile(
                              title: Text(
                                'الرنين حتى في الوضع الصامت (Silent)',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                'يضمن تشغيل الأذان والتكبيرة حتى لو كان الهاتف صامتاً',
                                style: GoogleFonts.rubik(fontSize: 11.5),
                              ),
                              value: _ringOnSilent,
                              activeThumbColor: AppColors.accent,
                              onChanged: (val) => setState(() => _ringOnSilent = val),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              title: Text(
                                'كتم الصوت تلقائياً عند قلب الهاتف 🔕',
                                style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              subtitle: Text(
                                'إذا كان الهاتف مقلوباً على شاشته أو قلبته أثناء الرنين يصبح صامتاً فوراً',
                                style: GoogleFonts.rubik(fontSize: 11.5),
                              ),
                              value: _flipToSilence,
                              activeThumbColor: AppColors.accent,
                              onChanged: (val) => setState(() => _flipToSilence = val),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  ],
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

  Widget _buildModeTogglePair({
    required String leftLabel,
    required String rightLabel,
    required bool isRightSelected,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: !isRightSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  leftLabel,
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: !isRightSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(true),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isRightSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  rightLabel,
                  style: GoogleFonts.rubik(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: isRightSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
