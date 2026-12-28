import '../entities/wird_entity.dart';

class WirdScheduleValidator {
  static int toMinutes(int hour, int minute) => hour * 60 + minute;

  static int circularMinuteDiff(int m1, int m2) {
    final diff = (m1 - m2).abs();
    return diff < (1440 - diff) ? diff : (1440 - diff);
  }

  static int strToMinutes(String timeStr) {
    final parts = timeStr.split(':');
    if (parts.length < 2) return 0;
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  static bool _daysOverlap(List<int>? daysA, List<int> daysB) {
    if (daysA == null || daysA.isEmpty || daysB.isEmpty) return true;
    return daysA.any(daysB.contains);
  }

  /// Validates the scheduling of a new or updated Wird against prayer times,
  /// other scheduled wirds, and Islamic time guidelines.
  ///
  /// Returns a human-readable Arabic conflict warning string, or null if valid.
  static String? validate({
    required String title,
    required String type,
    required String scheduleType,
    required int selectedHour,
    required int selectedMinute,
    required List<WirdEntity> otherWirds,
    Map<String, String>? prayerTimesMap,
    int preAlarm = 10,
    List<int>? selectedDays,
  }) {
    final trimmedTitle = title.trim();
    final isSleep = (type == 'sleep' || trimmedTitle.contains('نوم') || trimmedTitle.contains('النوم'));

    final activeOverlappingWirds = otherWirds
        .where((w) => w.isActive && _daysOverlap(selectedDays, w.selectedDays))
        .toList();

    // Find if user already has an active overlapping sleep wird
    WirdEntity? sleepWird;
    for (final w in activeOverlappingWirds) {
      if (w.type == 'sleep' || w.title.contains('نوم') || w.title.contains('النوم')) {
        sleepWird = w;
        break;
      }
    }

    if (scheduleType == 'fixed_time') {
      final selectedMinutes = toMinutes(selectedHour, selectedMinute);
      final fajrMin = (prayerTimesMap != null && prayerTimesMap['fajr'] != null)
          ? strToMinutes(prayerTimesMap['fajr']!)
          : 240; // Default 04:00
      final ishaMin = (prayerTimesMap != null && prayerTimesMap['isha'] != null)
          ? strToMinutes(prayerTimesMap['isha']!)
          : 1140; // Default 19:00

      int dayOffset(int minutes) => (minutes - fajrMin + 1440) % 1440;

      // 1. أذكار الصباح والمساء
      if ((trimmedTitle.contains('صباح') || trimmedTitle.contains('الصباح')) && selectedHour >= 12) {
        return 'أذكار الصباح يكون وقتها في أول النهار (من الفجر حتى الضحى قبل أذان الظهر). يرجى اختيار موعد صباحي ☀️';
      }
      if ((trimmedTitle.contains('مساء') || trimmedTitle.contains('المساء')) && (selectedHour < 15 && selectedHour >= 4)) {
        return 'أذكار المساء يبدأ وقتها بعد صلاة العصر وحتى العشاء. يرجى اختيار موعد مسائي 🌙';
      }

      // 2. تعارض أوقات الصلاة (ترك 15 دقيقة على الأقل)
      if (prayerTimesMap != null) {
        const prayers = {
          'fajr': 'الفجر',
          'dhuhr': 'الظهر',
          'asr': 'العصر',
          'maghrib': 'المغرب',
          'isha': 'العشاء',
        };

        for (final entry in prayers.entries) {
          final timeStr = prayerTimesMap[entry.key];
          if (timeStr != null) {
            final pMin = strToMinutes(timeStr);
            if (circularMinuteDiff(selectedMinutes, pMin) < 15) {
              final suggestedMin = (pMin + 15) % 1440;
              final sH = (suggestedMin ~/ 60).toString().padLeft(2, '0');
              final sM = (suggestedMin % 60).toString().padLeft(2, '0');
              return 'يوجد تعارض مع موعد صلاة ${entry.value} (الساعة $timeStr) 🕌\nيجب ترك 15 دقيقة على الأقل بعد الأذان لأداء الصلاة والسنن.\nالموعد المقترح: $sH:$sM أو بعدها.';
            }
          }
        }
      }

      // 3. قواعد ورد النوم (يدعم الأوقات بعد منتصف الليل حتى قبل الفجر)
      if (isSleep) {
        final isValidNightSleep = selectedMinutes >= ishaMin || selectedMinutes < fajrMin;
        if (!isValidNightSleep) {
          return 'لا يمكن جعل ورد النوم قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲';
        }

        // ورد النوم هو الحد الأقصى لليوم: لا يجوز وجود أوراد بعده (حتى الفجر)
        final sleepOffset = dayOffset(selectedMinutes);
        for (final other in activeOverlappingWirds) {
          if (other.scheduleType == 'fixed_time' && other.fixedTime != null) {
            final otherMin = strToMinutes(other.fixedTime!);
            final otherOffset = dayOffset(otherMin);
            if (otherOffset > sleepOffset) {
              return 'يوجد ورد آخر مجدول بعد موعد نومك المحدد («${other.title}» الساعة ${other.fixedTime}) 🌙\nورد النوم هو الحد الأقصى لليوم؛ يرجى تعديل مواعيد أورادك لتكون قبل موعد النوم.';
            }
          }
        }
      } else {
        // إذا كان هناك ورد نوم موجود، لا يجوز إنشاء ورد بعده (بين النوم والفجر)
        if (sleepWird != null && sleepWird.fixedTime != null) {
          final sleepMin = strToMinutes(sleepWird.fixedTime!);
          final sleepOffset = dayOffset(sleepMin);
          final selectedOffset = dayOffset(selectedMinutes);
          if (selectedOffset >= sleepOffset) {
            return 'لا يمكن إنشاء أو تعديل الورد ليكون بعد موعد ورد النوم المحدد («${sleepWird.title}» الساعة ${sleepWird.fixedTime}) 🛌\nورد النوم هو الحد الأقصى لليوم لتستيقظ لصلاة الفجر بنشاط وبركة.';
          }
        }
      }

      // 4. تعارض المواعيد مع الأوراد الأخرى في نفس الوقت
      for (final other in activeOverlappingWirds) {
        if (other.scheduleType == 'fixed_time' && other.fixedTime != null) {
          final otherMin = strToMinutes(other.fixedTime!);
          if (circularMinuteDiff(selectedMinutes, otherMin) < 15) {
            return 'يوجد تعارض في الموعد مع ورد «${other.title}» المجدول في تمام الساعة ${other.fixedTime} ⏰\nيرجى ترك فارق زمني 15 دقيقة على الأقل بين الأوراد لتتمكن من إتمامها.';
          }
        }
      }
    }

    return null;
  }
}
