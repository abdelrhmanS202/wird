import '../../domain/entities/khatmah_entity.dart';

class KhatmahModel extends KhatmahEntity {
  const KhatmahModel({
    required super.id,
    super.title,
    required super.targetDays,
    required super.startPage,
    required super.currentPage,
    required super.dailyTargetPages,
    required super.startDate,
    required super.expectedEndDate,
    required super.isCompleted,
    super.isActive = true,
    super.bonusPages = 0,
  });

  factory KhatmahModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final isCompleted = json['is_completed'] as bool? ?? false;
    return KhatmahModel(
      id: (json['id'] as num?)?.toInt() ?? 1,
      title: json['title'] as String?,
      targetDays: ((json['target_days'] as num?)?.toInt() ?? 30).clamp(1, 3650),
      startPage: ((json['start_page'] as num?)?.toInt() ?? 1).clamp(1, 604),
      currentPage: ((json['current_page'] as num?)?.toInt() ?? 1).clamp(1, 604),
      dailyTargetPages: ((json['daily_target_pages'] as num?)?.toInt() ?? 20).clamp(1, 604),
      startDate: json['start_date'] != null
          ? (DateTime.tryParse(json['start_date'].toString()) ?? now)
          : now,
      expectedEndDate: json['expected_end_date'] != null
          ? (DateTime.tryParse(json['expected_end_date'].toString()) ?? now.add(const Duration(days: 30)))
          : now.add(const Duration(days: 30)),
      isCompleted: isCompleted,
      isActive: json['is_active'] as bool? ?? !isCompleted,
      bonusPages: (json['bonus_pages'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'target_days': targetDays,
      'start_page': startPage,
      'current_page': currentPage,
      'daily_target_pages': dailyTargetPages,
      'start_date': startDate.toIso8601String(),
      'expected_end_date': expectedEndDate.toIso8601String(),
      'is_completed': isCompleted,
      'is_active': isActive,
      'bonus_pages': bonusPages,
    };
  }

  KhatmahModel copyWith({
    int? id,
    String? title,
    int? targetDays,
    int? startPage,
    int? currentPage,
    int? dailyTargetPages,
    DateTime? startDate,
    DateTime? expectedEndDate,
    bool? isCompleted,
    bool? isActive,
    int? bonusPages,
  }) {
    return KhatmahModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetDays: targetDays ?? this.targetDays,
      startPage: startPage ?? this.startPage,
      currentPage: currentPage ?? this.currentPage,
      dailyTargetPages: dailyTargetPages ?? this.dailyTargetPages,
      startDate: startDate ?? this.startDate,
      expectedEndDate: expectedEndDate ?? this.expectedEndDate,
      isCompleted: isCompleted ?? this.isCompleted,
      isActive: isActive ?? this.isActive,
      bonusPages: bonusPages ?? this.bonusPages,
    );
  }
}
