import '../../domain/entities/wird_entity.dart';

class WirdModel extends WirdEntity {
  const WirdModel({
    required super.id,
    required super.title,
    required super.type,
    super.scheduleType = 'fixed_time',
    super.fixedTime,
    super.prayerName,
    super.offsetMinutes = 0,
    super.preAlarmMinutes = 10,
    super.sleepGuardMode = 'auto_block',
    super.sleepSnoozeMinutes = 10,
    super.blockSocialMedia = false,
    super.blockBeforeMinutes = 0,
    super.alertSoundRaw,
    super.alertRingMode = 'app_sound',
    super.ringOnSilent = false,
    super.boostVolume = false,
    super.customSoundName,
    super.targetUnits = 1,
    super.unitLabel = 'صفحة',
    super.frequency = 'daily',
    super.selectedDays = const [],
    super.durationPlan = 'lifetime',
    super.mediaLink,
    super.currentPage = 1,
    super.todayCompletedFromPage,
    super.todayCompletedToPage,
    super.lastCompletedDate,
    super.pendingPhysicalPledge = false,
    super.isActive = true,
  });

  factory WirdModel.fromJson(Map<String, dynamic> json) {
    List<int> parsedDays = [];
    if (json['selected_days'] != null) {
      if (json['selected_days'] is List) {
        parsedDays = (json['selected_days'] as List)
            .map((e) => int.tryParse(e.toString()) ?? 0)
            .toList();
      }
    }

    String? lastDate = json['last_completed_date'] as String?;
    // If backend returns 'is_completed_today' as boolean without date, provide today's date if true
    if (lastDate == null && json['is_completed_today'] == true) {
      final now = DateTime.now();
      lastDate = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    }

    return WirdModel(
      id: json['id'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      title: json['title'] as String? ?? 'ورد يومي',
      type: json['type'] as String? ?? 'quran',
      scheduleType: json['schedule_type'] as String? ?? 'fixed_time',
      fixedTime: json['fixed_time'] as String?,
      prayerName: json['prayer_name'] as String?,
      offsetMinutes: json['offset_minutes'] as int? ?? 0,
      preAlarmMinutes: json['pre_alarm_minutes'] as int? ?? 10,
      sleepGuardMode: json['sleep_guard_mode'] as String? ?? 'auto_block',
      sleepSnoozeMinutes: (json['sleep_snooze_minutes'] as int? ?? 10).clamp(5, 30),
      blockSocialMedia: json['block_social_media'] as bool? ?? (json['type'] == 'sleep'),
      blockBeforeMinutes: json['block_before_minutes'] as int? ?? 0,
      alertSoundRaw: json['alert_sound_raw'] as String?,
      alertRingMode: json['alert_ring_mode'] as String? ?? 'app_sound',
      ringOnSilent: json['ring_on_silent'] as bool? ?? false,
      boostVolume: json['boost_volume'] as bool? ?? false,
      customSoundName: json['custom_sound_name'] as String?,
      targetUnits: json['target_units'] as int? ?? 1,
      unitLabel: json['unit_label'] as String? ?? 'صفحة',
      frequency: json['frequency'] as String? ?? 'daily',
      selectedDays: parsedDays,
      durationPlan: json['duration_plan'] as String? ?? 'lifetime',
      mediaLink: json['media_link'] as String?,
      currentPage: json['current_page'] as int? ?? 1,
      todayCompletedFromPage: json['today_completed_from_page'] as int?,
      todayCompletedToPage: json['today_completed_to_page'] as int?,
      lastCompletedDate: lastDate,
      pendingPhysicalPledge: json['pending_physical_pledge'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'schedule_type': scheduleType,
      'fixed_time': fixedTime,
      'prayer_name': prayerName,
      'offset_minutes': offsetMinutes,
      'pre_alarm_minutes': preAlarmMinutes,
      'sleep_guard_mode': sleepGuardMode,
      'sleep_snooze_minutes': sleepSnoozeMinutes,
      'block_social_media': blockSocialMedia,
      'block_before_minutes': blockBeforeMinutes,
      'alert_sound_raw': alertSoundRaw,
      'alert_ring_mode': alertRingMode,
      'ring_on_silent': ringOnSilent,
      'boost_volume': boostVolume,
      'custom_sound_name': customSoundName,
      'target_units': targetUnits,
      'unit_label': unitLabel,
      'frequency': frequency,
      'selected_days': selectedDays,
      'duration_plan': durationPlan,
      'media_link': mediaLink,
      'current_page': currentPage,
      'today_completed_from_page': todayCompletedFromPage,
      'today_completed_to_page': todayCompletedToPage,
      'last_completed_date': lastCompletedDate,
      'pending_physical_pledge': pendingPhysicalPledge,
      'is_active': isActive,
      'is_completed_today': isCompletedToday,
    };
  }

  WirdModel copyWith({
    int? id,
    String? title,
    String? type,
    String? scheduleType,
    String? fixedTime,
    String? prayerName,
    int? offsetMinutes,
    int? preAlarmMinutes,
    String? sleepGuardMode,
    int? sleepSnoozeMinutes,
    bool? blockSocialMedia,
    int? blockBeforeMinutes,
    String? alertSoundRaw,
    String? alertRingMode,
    bool? ringOnSilent,
    bool? boostVolume,
    String? customSoundName,
    int? targetUnits,
    String? unitLabel,
    String? frequency,
    List<int>? selectedDays,
    String? durationPlan,
    String? mediaLink,
    int? currentPage,
    int? todayCompletedFromPage,
    int? todayCompletedToPage,
    bool clearTodayCompletedPages = false,
    String? lastCompletedDate,
    bool? pendingPhysicalPledge,
    bool? isActive,
    bool? isCompletedToday,
  }) {
    String? resolvedLastDate = lastCompletedDate ?? this.lastCompletedDate;
    if (isCompletedToday != null) {
      if (isCompletedToday) {
        final now = DateTime.now();
        resolvedLastDate = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      } else {
        resolvedLastDate = null;
      }
    }

    return WirdModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      scheduleType: scheduleType ?? this.scheduleType,
      fixedTime: fixedTime ?? this.fixedTime,
      prayerName: prayerName ?? this.prayerName,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      preAlarmMinutes: preAlarmMinutes ?? this.preAlarmMinutes,
      sleepGuardMode: sleepGuardMode ?? this.sleepGuardMode,
      sleepSnoozeMinutes: sleepSnoozeMinutes ?? this.sleepSnoozeMinutes,
      blockSocialMedia: blockSocialMedia ?? this.blockSocialMedia,
      blockBeforeMinutes: blockBeforeMinutes ?? this.blockBeforeMinutes,
      alertSoundRaw: alertSoundRaw ?? this.alertSoundRaw,
      alertRingMode: alertRingMode ?? this.alertRingMode,
      ringOnSilent: ringOnSilent ?? this.ringOnSilent,
      boostVolume: boostVolume ?? this.boostVolume,
      customSoundName: customSoundName ?? this.customSoundName,
      targetUnits: targetUnits ?? this.targetUnits,
      unitLabel: unitLabel ?? this.unitLabel,
      frequency: frequency ?? this.frequency,
      selectedDays: selectedDays ?? this.selectedDays,
      durationPlan: durationPlan ?? this.durationPlan,
      mediaLink: mediaLink ?? this.mediaLink,
      currentPage: currentPage ?? this.currentPage,
      todayCompletedFromPage: clearTodayCompletedPages
          ? null
          : (todayCompletedFromPage ?? this.todayCompletedFromPage),
      todayCompletedToPage: clearTodayCompletedPages
          ? null
          : (todayCompletedToPage ?? this.todayCompletedToPage),
      lastCompletedDate: resolvedLastDate,
      pendingPhysicalPledge: pendingPhysicalPledge ?? this.pendingPhysicalPledge,
      isActive: isActive ?? this.isActive,
    );
  }
}
