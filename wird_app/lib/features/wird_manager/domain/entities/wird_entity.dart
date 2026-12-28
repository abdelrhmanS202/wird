import 'package:equatable/equatable.dart';

class WirdEntity extends Equatable {
  final int id;
  final String title;
  final String type; // quran, reading, youtube, custom, hadith
  final String scheduleType; // fixed_time, prayer_linked
  final String? fixedTime;
  final String? prayerName;
  final int offsetMinutes;
  final int preAlarmMinutes;
  final String sleepGuardMode; // auto_block, notify_then_block
  final int sleepSnoozeMinutes; // 5..30
  final bool blockSocialMedia;
  final int blockBeforeMinutes;
  final String? alertSoundRaw;
  final String alertRingMode; // ring_loud, app_sound, silent
  final bool ringOnSilent;
  final bool boostVolume;
  final String? customSoundName;
  final int targetUnits;
  final String unitLabel;
  final String frequency; // daily, every_other_day, weekly, custom_days
  final List<int> selectedDays; // [0..6] (0: Sun, 1: Mon, 2: Tue, 3: Wed, 4: Thu, 5: Fri, 6: Sat)
  final String durationPlan; // week, month, three_months, lifetime
  final String? mediaLink;
  final int currentPage; // Next upcoming Quran start page (1..604)
  final int? todayCompletedFromPage; // What was read today (start)
  final int? todayCompletedToPage; // What was read today (end)
  final String? lastCompletedDate; // 'YYYY-MM-DD'
  final bool pendingPhysicalPledge; // Awaiting physical mushaf confirmation
  final bool isActive;

  const WirdEntity({
    required this.id,
    required this.title,
    required this.type,
    this.scheduleType = 'fixed_time',
    this.fixedTime,
    this.prayerName,
    this.offsetMinutes = 0,
    this.preAlarmMinutes = 10,
    this.sleepGuardMode = 'auto_block',
    this.sleepSnoozeMinutes = 10,
    this.blockSocialMedia = false,
    this.blockBeforeMinutes = 0,
    this.alertSoundRaw,
    this.alertRingMode = 'app_sound',
    this.ringOnSilent = false,
    this.boostVolume = false,
    this.customSoundName,
    this.targetUnits = 1,
    this.unitLabel = 'صفحة',
    this.frequency = 'daily',
    this.selectedDays = const [],
    this.durationPlan = 'lifetime',
    this.mediaLink,
    this.currentPage = 1,
    this.todayCompletedFromPage,
    this.todayCompletedToPage,
    this.lastCompletedDate,
    this.pendingPhysicalPledge = false,
    this.isActive = true,
  });

  /// Check if today's date matches lastCompletedDate ('YYYY-MM-DD')
  bool get isCompletedToday {
    if (lastCompletedDate == null) return false;
    final now = DateTime.now();
    final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return lastCompletedDate == todayStr;
  }

  /// Range for display
  int get todayStartPage {
    if (isCompletedToday && todayCompletedFromPage != null) {
      return todayCompletedFromPage!;
    }
    return currentPage;
  }

  int get todayEndPage {
    if (isCompletedToday && todayCompletedToPage != null) {
      return todayCompletedToPage!;
    }
    final maxPage = type == 'quran' ? 604 : 10000;
    return (currentPage + targetUnits - 1).clamp(1, maxPage);
  }

  /// Quran progress metrics
  double get quranProgressPercentage {
    if (isCompletedToday && (todayCompletedToPage ?? 0) >= 604) {
      return 1.0;
    }
    return (currentPage / 604).clamp(0.0, 1.0);
  }

  int get remainingQuranPages {
    if (isCompletedToday && (todayCompletedToPage ?? 0) >= 604) {
      return 0;
    }
    return (604 - currentPage).clamp(0, 604);
  }

  int get estimatedDaysToFinish {
    if (targetUnits <= 0) return 604;
    return (remainingQuranPages / targetUnits).ceil();
  }

  /// Check if this wird is scheduled for today
  bool get isDueToday {
    final now = DateTime.now();
    final todayWeekday = now.weekday % 7; // 0: Sun, 1: Mon, ..., 6: Sat

    if (frequency == 'daily') {
      return true;
    } else if (frequency == 'every_other_day') {
      if (lastCompletedDate != null) {
        try {
          final parts = lastCompletedDate!.split('-');
          if (parts.length == 3) {
            final lastDate = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
            final todayDate = DateTime(now.year, now.month, now.day);
            final diffDays = todayDate.difference(lastDate).inDays;

            if (diffDays == 0) {
              // Completed today, so it is shown as completed today
              return true;
            } else if (diffDays == 1) {
              // Completed yesterday -> today is an off day! Does not show today!
              return false;
            } else {
              // 2 or more days have passed -> Due today!
              return true;
            }
          }
        } catch (_) {
          return true;
        }
      }
      return true;
    } else if (frequency == 'custom_days' || frequency == 'weekly') {
      if (selectedDays.isEmpty) return true;
      if (isCompletedToday) return true;
      return selectedDays.contains(todayWeekday);
    }
    return true;
  }

  @override
  List<Object?> get props => [
        id,
        title,
        type,
        scheduleType,
        fixedTime,
        prayerName,
        offsetMinutes,
        preAlarmMinutes,
        sleepGuardMode,
        sleepSnoozeMinutes,
        blockSocialMedia,
        blockBeforeMinutes,
        alertSoundRaw,
        alertRingMode,
        ringOnSilent,
        boostVolume,
        customSoundName,
        targetUnits,
        unitLabel,
        frequency,
        selectedDays,
        durationPlan,
        mediaLink,
        currentPage,
        todayCompletedFromPage,
        todayCompletedToPage,
        lastCompletedDate,
        pendingPhysicalPledge,
        isActive,
      ];
}
