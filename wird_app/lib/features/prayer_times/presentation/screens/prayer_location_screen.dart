import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/egypt_locations.dart';
import '../cubit/prayer_times_cubit.dart';

class PrayerLocationScreen extends StatefulWidget {
  const PrayerLocationScreen({super.key});

  @override
  State<PrayerLocationScreen> createState() => _PrayerLocationScreenState();
}

class _PrayerLocationScreenState extends State<PrayerLocationScreen> {
  late bool _useGps;
  String _selectedGov = 'الشرقية';
  late String _selectedCity;
  late int _selectedMethod;
  String _currentFullAddress = '';
  bool _isLocatingGps = false;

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
    _currentFullAddress = service.savedFullAddress;

    for (final gov in EgyptLocations.governorates) {
      if (gov.cities.any((c) => c.name == _selectedCity)) {
        _selectedGov = gov.name;
        break;
      }
    }
  }

  Future<void> _detectGpsLocation() async {
    setState(() => _isLocatingGps = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('يرجى تفعيل خدمة الموقع (GPS) من إعدادات الهاتف')),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('يرجى السماح للتطبيق بالوصول إلى الموقع')),
          );
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      );
      if (!mounted) return;
      setState(() {
        _useGps = true;
        _currentFullAddress =
            'الموقع التلقائي (GPS) • (${pos.latitude.toStringAsFixed(3)}° N, ${pos.longitude.toStringAsFixed(3)}° E)';
      });
      await context.read<PrayerTimesCubit>().updateCityAndCountry(
            city: _selectedCity.isNotEmpty ? _selectedCity : 'موقعي الحالي',
            country: 'مصر',
            latitude: pos.latitude,
            longitude: pos.longitude,
            method: _selectedMethod,
            useGps: true,
            fullAddress: _currentFullAddress,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديد الموقع وتحديث المواقيت بنجاح ✓'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تحديد الموقع تلقائياً، يمكنك الاختيار يدوياً')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocatingGps = false);
    }
  }

  Future<void> _saveAndPop() async {
    final cubit = context.read<PrayerTimesCubit>();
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
      final full =
          'جمهورية مصر العربية • $_selectedGov • ${cityLoc.name} (${cityLoc.latitude.toStringAsFixed(3)}° N, ${cityLoc.longitude.toStringAsFixed(3)}° E)';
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'الموقع الجغرافي للمواقيت',
          style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'تحديد الموقع',
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: Text(
                          'اختيار يدوي',
                          style: GoogleFonts.rubik(
                            fontSize: 13,
                            fontWeight: !_useGps ? FontWeight.bold : FontWeight.normal,
                            color: !_useGps ? Colors.white : null,
                          ),
                        ),
                        selected: !_useGps,
                        showCheckmark: false,
                        side: BorderSide.none,
                        onSelected: (v) {
                          if (v) setState(() => _useGps = false);
                        },
                        selectedColor: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: Text(
                          'تلقائي (GPS)',
                          style: GoogleFonts.rubik(
                            fontSize: 13,
                            fontWeight: _useGps ? FontWeight.bold : FontWeight.normal,
                            color: _useGps ? Colors.white : null,
                          ),
                        ),
                        selected: _useGps,
                        showCheckmark: false,
                        side: BorderSide.none,
                        onSelected: (v) {
                          if (v) _detectGpsLocation();
                        },
                        selectedColor: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                if (_isLocatingGps) ...[
                  const SizedBox(height: 12),
                  const Center(child: CircularProgressIndicator()),
                ],
                if (!_useGps) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedGov,
                    decoration: InputDecoration(
                      labelText: 'المحافظة / المنطقة',
                      labelStyle: GoogleFonts.rubik(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
                    ),
                    items: EgyptLocations.governorates
                        .map((g) => DropdownMenuItem(value: g.name, child: Text(g.name, style: GoogleFonts.rubik())))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      final gov = EgyptLocations.governorates.firstWhere((g) => g.name == val);
                      setState(() {
                        _selectedGov = val;
                        _selectedCity = gov.cities.first.name;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: currentGov.cities.any((c) => c.name == _selectedCity)
                        ? _selectedCity
                        : currentGov.cities.first.name,
                    decoration: InputDecoration(
                      labelText: 'المدينة / المركز',
                      labelStyle: GoogleFonts.rubik(),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
                    ),
                    items: currentGov.cities
                        .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name, style: GoogleFonts.rubik())))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCity = val);
                    },
                  ),
                ] else if (_currentFullAddress.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    _currentFullAddress,
                    style: GoogleFonts.rubik(fontSize: 12, color: AppColors.primary),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'طريقة الحساب الفلكية',
                  style: GoogleFonts.rubik(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _methods.any((m) => m['id'] == _selectedMethod) ? _selectedMethod : 5,
                  isExpanded: true,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: _methods
                      .map((m) => DropdownMenuItem<int>(
                            value: m['id'] as int,
                            child: Text(m['name'] as String, style: GoogleFonts.rubik(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedMethod = val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _saveAndPop,
            icon: const Icon(Icons.check_circle_rounded),
            label: Text('حفظ الموقع وتحديث المواقيت', style: GoogleFonts.rubik(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}
