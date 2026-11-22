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
    int? targetUnits,
    String? unitLabel,
    String? frequency,
    List<int>? selectedDays,
    String? durationPlan,
    String? mediaLink,
    int? currentPage,
    int? todayCompletedFromPage,
    int? todayCompletedToPage,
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
      targetUnits: targetUnits ?? this.targetUnits,
      unitLabel: unitLabel ?? this.unitLabel,
      frequency: frequency ?? this.frequency,
      selectedDays: selectedDays ?? this.selectedDays,
      durationPlan: durationPlan ?? this.durationPlan,
      mediaLink: mediaLink ?? this.mediaLink,
      currentPage: currentPage ?? this.currentPage,
      todayCompletedFromPage: todayCompletedFromPage ?? this.todayCompletedFromPage,
      todayCompletedToPage: todayCompletedToPage ?? this.todayCompletedToPage,
      lastCompletedDate: resolvedLastDate,
      pendingPhysicalPledge: pendingPhysicalPledge ?? this.pendingPhysicalPledge,
      isActive: isActive ?? this.isActive,
    );
  }
}
