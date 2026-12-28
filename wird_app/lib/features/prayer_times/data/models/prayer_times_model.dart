import 'package:flutter/material.dart';

class NextPrayerInfo {
  final String key;
  final String arabicName;
  final String rawTime;
  final String formattedTime;
  final DateTime targetDateTime;
  final Duration remaining;
  final String currentActiveKey;
  final String currentActiveName;

  const NextPrayerInfo({
    required this.key,
    required this.arabicName,
    required this.rawTime,
    required this.formattedTime,
    required this.targetDateTime,
    required this.remaining,
    required this.currentActiveKey,
    required this.currentActiveName,
  });
}

class PrayerItemDisplay {
  final String key;
  final String arabicName;
  final String rawTime;
  final String formattedTime;
  final IconData icon;
  final bool isNext;
  final bool isCurrent;

  const PrayerItemDisplay({
    required this.key,
    required this.arabicName,
    required this.rawTime,
    required this.formattedTime,
    required this.icon,
    required this.isNext,
    required this.isCurrent,
  });
}

class PrayerTimesModel {
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final String? lastThird;
  final String gregorianDate;
  final String hijriDate;
  final String city;
  final String country;

  const PrayerTimesModel({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    this.lastThird,
    required this.gregorianDate,
    required this.hijriDate,
    required this.city,
    required this.country,
  });

  Map<String, dynamic> toJson() => {
        'fajr': fajr,
        'sunrise': sunrise,
        'dhuhr': dhuhr,
        'asr': asr,
        'maghrib': maghrib,
        'isha': isha,
        'lastThird': lastThird,
        'gregorianDate': gregorianDate,
        'hijriDate': hijriDate,
        'city': city,
        'country': country,
      };

  factory PrayerTimesModel.defaultCairo() {
    return const PrayerTimesModel(
      fajr: '04:55',
      sunrise: '06:25',
      dhuhr: '11:45',
      asr: '14:45',
      maghrib: '17:05',
      isha: '18:25',
      lastThird: '01:50',
      gregorianDate: '20 Nov 2026',
      hijriDate: '10 جمادى الآخرة 1448 هـ',
      city: 'العاشر من رمضان',
      country: 'مصر',
    );
  }

  factory PrayerTimesModel.fromJson(Map<String, dynamic> json) {
    return PrayerTimesModel(
      fajr: json['fajr'] ?? '04:54',
      sunrise: json['sunrise'] ?? '06:24',
      dhuhr: json['dhuhr'] ?? '11:41',
      asr: json['asr'] ?? '14:37',
      maghrib: json['maghrib'] ?? '16:57',
      isha: json['isha'] ?? '18:18',
      lastThird: json['lastThird'],
      gregorianDate: json['gregorianDate'] ?? '',
      hijriDate: json['hijriDate'] ?? '',
      city: json['city'] ?? 'القاهرة',
      country: json['country'] ?? 'مصر',
    );
  }

  factory PrayerTimesModel.fromAladhanJson(
    Map<String, dynamic> json, {
    String city = 'القاهرة',
    String country = 'مصر',
  }) {
    final timings = json['timings'] as Map<String, dynamic>;
    final date = json['date'] as Map<String, dynamic>?;
    final hijri = date?['hijri'] as Map<String, dynamic>?;
    final hijriMonth = hijri?['month']?['ar'] ?? '';
    final hijriDay = hijri?['day'] ?? '';
    final hijriYear = hijri?['year'] ?? '';
    final hijriFormatted = '$hijriDay $hijriMonth $hijriYear هـ'.trim();

    return PrayerTimesModel(
      fajr: _cleanTime(timings['Fajr']),
      sunrise: _cleanTime(timings['Sunrise']),
      dhuhr: _cleanTime(timings['Dhuhr']),
      asr: _cleanTime(timings['Asr']),
      maghrib: _cleanTime(timings['Maghrib']),
      isha: _cleanTime(timings['Isha']),
      lastThird: timings['Lastthird'] != null ? _cleanTime(timings['Lastthird']) : null,
      gregorianDate: date?['readable'] ?? '',
      hijriDate: hijriFormatted.isNotEmpty ? hijriFormatted : '10 جمادى الآخرة 1448 هـ',
      city: city,
      country: country,
    );
  }

  static String _cleanTime(dynamic raw) {
    if (raw == null) return '00:00';
    final s = raw.toString();
    final match = RegExp(r'\d{1,2}:\d{2}').firstMatch(s);
    return match?.group(0) ?? s;
  }

  /// Converts a 24-hr raw time string (e.g. "14:37") into authentic Arabic 12-hr format (e.g. "02:37 م")
  static String formatTo12Hour(String rawTime) {
    final parts = rawTime.split(':');
    if (parts.length < 2) return rawTime;
    int hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1].padLeft(2, '0');
    final period = hour >= 12 ? 'م' : 'ص';
    if (hour == 0) {
      hour = 12;
    } else if (hour > 12) {
      hour -= 12;
    }
    final hourStr = hour.toString().padLeft(2, '0');
    return '$hourStr:$minute $period';
  }

  DateTime getPrayerDateTime(String key, [DateTime? base]) {
    final now = base ?? DateTime.now();
    String raw = fajr;
    switch (key.toLowerCase()) {
      case 'fajr':
        raw = fajr;
        break;
      case 'sunrise':
        raw = sunrise;
        break;
      case 'dhuhr':
        raw = dhuhr;
        break;
      case 'asr':
        raw = asr;
        break;
      case 'maghrib':
        raw = maghrib;
        break;
      case 'isha':
        raw = isha;
        break;
      case 'lastthird':
        raw = lastThird ?? '01:55';
        break;
    }

    final parts = raw.split(':');
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  /// Returns the estimated time when congregation prayer ends
  /// Standard: 15 minutes for Iqama + 20 minutes for Salah & Sunnah = 35 minutes after Azan
  DateTime getPostPrayerFinishTime(String key, {int iqamaMinutes = 15, int salahMinutes = 20, DateTime? base}) {
    final azanTime = getPrayerDateTime(key, base);
    return azanTime.add(Duration(minutes: iqamaMinutes + salahMinutes));
  }

  /// Calculates the next prayer, current active prayer, and remaining duration
  NextPrayerInfo getNextPrayer([DateTime? customNow]) {
    final now = customNow ?? DateTime.now();

    final prayers = [
      {'key': 'fajr', 'name': 'الفجر', 'time': fajr},
      {'key': 'sunrise', 'name': 'الشروق', 'time': sunrise},
      {'key': 'dhuhr', 'name': 'الظهر', 'time': dhuhr},
      {'key': 'asr', 'name': 'العصر', 'time': asr},
      {'key': 'maghrib', 'name': 'المغرب', 'time': maghrib},
      {'key': 'isha', 'name': 'العشاء', 'time': isha},
    ];

    for (int i = 0; i < prayers.length; i++) {
      final pTime = getPrayerDateTime(prayers[i]['key']!, now);
      if (pTime.isAfter(now)) {
        final currentIdx = (i - 1 + prayers.length) % prayers.length;
        return NextPrayerInfo(
          key: prayers[i]['key']!,
          arabicName: prayers[i]['name']!,
          rawTime: prayers[i]['time']!,
          formattedTime: formatTo12Hour(prayers[i]['time']!),
          targetDateTime: pTime,
          remaining: pTime.difference(now),
          currentActiveKey: prayers[currentIdx]['key']!,
          currentActiveName: prayers[currentIdx]['name']!,
        );
      }
    }

    // If after Isha: next prayer is tomorrow's Fajr (use calendar day +1 to stay accurate across DST transitions)
    final todayFajr = getPrayerDateTime('fajr', now);
    final tomorrowFajr = DateTime(
      todayFajr.year,
      todayFajr.month,
      todayFajr.day + 1,
      todayFajr.hour,
      todayFajr.minute,
    );
    return NextPrayerInfo(
      key: 'fajr',
      arabicName: 'الفجر',
      rawTime: fajr,
      formattedTime: formatTo12Hour(fajr),
      targetDateTime: tomorrowFajr,
      remaining: tomorrowFajr.difference(now),
      currentActiveKey: 'isha',
      currentActiveName: 'العشاء',
    );
  }

  /// Returns list of all main prayer items for horizontal strip display
  List<PrayerItemDisplay> getDisplayList([DateTime? customNow]) {
    final nextInfo = getNextPrayer(customNow);
    final definitions = [
      {'key': 'fajr', 'name': 'الفجر', 'time': fajr, 'icon': Icons.wb_twilight_rounded},
      {'key': 'sunrise', 'name': 'الشروق', 'time': sunrise, 'icon': Icons.wb_sunny_outlined},
      {'key': 'dhuhr', 'name': 'الظهر', 'time': dhuhr, 'icon': Icons.wb_sunny_rounded},
      {'key': 'asr', 'name': 'العصر', 'time': asr, 'icon': Icons.wb_cloudy_rounded},
      {'key': 'maghrib', 'name': 'المغرب', 'time': maghrib, 'icon': Icons.nights_stay_outlined},
      {'key': 'isha', 'name': 'العشاء', 'time': isha, 'icon': Icons.nights_stay_rounded},
    ];

    return definitions.map((d) {
      final key = d['key'] as String;
      final raw = d['time'] as String;
      return PrayerItemDisplay(
        key: key,
        arabicName: d['name'] as String,
        rawTime: raw,
        formattedTime: formatTo12Hour(raw),
        icon: d['icon'] as IconData,
        isNext: key == nextInfo.key,
        isCurrent: key == nextInfo.currentActiveKey,
      );
    }).toList();
  }
}
