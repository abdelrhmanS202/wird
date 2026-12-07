import '../entities/wird_entity.dart';

class WirdScheduleValidator {
  static int toMinutes(int hour, int minute) => hour * 60 + minute;

  static int circularMinuteDiff(int m1, int m2) {
    final diff = (m1 - m2).abs();
    return diff < (1440 - diff) ? diff : (1440 - diff);
  }

  static int strToMinutes(String timeStr) {
    final parts = timeStr.split(':');
    return (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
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
  }) {
    final trimmedTitle = title.trim();
    final isSleep = (type == 'sleep' || trimmedTitle.contains('نوم') || trimmedTitle.contains('النوم'));

    // Find if user already has an active sleep wird
    WirdEntity? sleepWird;
    for (final w in otherWirds) {
      if (w.type == 'sleep' || w.title.contains('نوم') || w.title.contains('النوم')) {
        sleepWird = w;
        break;
      }
    }

    if (scheduleType == 'fixed_time') {
      final selectedMinutes = toMinutes(selectedHour, selectedMinute);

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

      // 3. قواعد ورد النوم
      if (isSleep) {
        if (prayerTimesMap != null && prayerTimesMap['isha'] != null) {
          final ishaMin = strToMinutes(prayerTimesMap['isha']!);
          if (selectedMinutes < ishaMin) {
            return 'لا يمكن جعل ورد النوم قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲';
          }
        } else if (selectedHour < 19 && selectedHour >= 4) {
          return 'لا يمكن جعل ورد النوم في أوقات النهار قبل صلاة العشاء! صلِّ العشاء أولاً ثم نم بارك الله فيك 🤲';
        }

        // ورد النوم هو الحد الأقصى لليوم: لا يجوز وجود أوراد بعده
        for (final other in otherWirds) {
          if (other.scheduleType == 'fixed_time' && other.fixedTime != null) {
            final otherMin = strToMinutes(other.fixedTime!);
            if (otherMin > selectedMinutes && otherMin < 1440) {
              return 'يوجد ورد آخر مجدول بعد موعد نومك المحدد («${other.title}» الساعة ${other.fixedTime}) 🌙\nورد النوم هو الحد الأقصى لليوم؛ يرجى تعديل مواعيد أورادك لتكون قبل موعد النوم.';
            }
          }
        }
      } else {
        // إذا كان هناك ورد نوم موجود، لا يجوز إنشاء ورد بعده
        if (sleepWird != null && sleepWird.fixedTime != null) {
          final sleepMin = strToMinutes(sleepWird.fixedTime!);
          if (selectedMinutes >= sleepMin) {
            return 'لا يمكن إنشاء أو تعديل الورد ليكون بعد موعد ورد النوم المحدد («${sleepWird.title}» الساعة ${sleepWird.fixedTime}) 🛌\nورد النوم هو الحد الأقصى لليوم لتستيقظ لصلاة الفجر بنشاط وبركة.';
          }
        }
      }

      // 4. تعارض المواعيد مع الأوراد الأخرى في نفس الوقت
      for (final other in otherWirds) {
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
