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
    super.bonusPages = 0,
  });

  factory KhatmahModel.fromJson(Map<String, dynamic> json) {
    return KhatmahModel(
      id: json['id'] as int? ?? 1,
      title: json['title'] as String?,
      targetDays: json['target_days'] as int? ?? 30,
      startPage: json['start_page'] as int? ?? 1,
      currentPage: json['current_page'] as int? ?? 1,
      dailyTargetPages: json['daily_target_pages'] as int? ?? 20,
      startDate: json['start_date'] != null
          ? DateTime.parse(json['start_date'] as String)
          : DateTime.now(),
      expectedEndDate: json['expected_end_date'] != null
          ? DateTime.parse(json['expected_end_date'] as String)
          : DateTime.now().add(const Duration(days: 30)),
      isCompleted: json['is_completed'] as bool? ?? false,
      bonusPages: json['bonus_pages'] as int? ?? 0,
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
      bonusPages: bonusPages ?? this.bonusPages,
    );
  }
}
