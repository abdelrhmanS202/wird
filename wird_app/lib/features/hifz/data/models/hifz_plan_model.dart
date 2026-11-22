import '../../domain/entities/hifz_plan_entity.dart';

class HifzPlanModel extends HifzPlanEntity {
  const HifzPlanModel({
    required super.id,
    required super.title,
    required super.surahNumber,
    required super.surahName,
    required super.startAyah,
    required super.endAyah,
    required super.totalAyahs,
    required super.targetRepeats,
    required super.completedRepeats,
    required super.progressPercentage,
    required super.selectedSheikhId,
    required super.echoPauseEnabled,
    required super.echoPauseSeconds,
    required super.status,
    required super.masteryScore,
    required super.isActive,
    super.lastPracticedAt,
    super.nextReviewAt,
  });

  factory HifzPlanModel.fromJson(Map<String, dynamic> json) {
    final start = (json['start_ayah'] as num?)?.toInt() ?? 1;
    final end = (json['end_ayah'] as num?)?.toInt() ?? 7;
    final total = (json['total_ayahs'] as num?)?.toInt() ?? (end - start + 1);
    final target = (json['target_repeats'] as num?)?.toInt() ?? 5;
    final completed = (json['completed_repeats'] as num?)?.toInt() ?? 0;
    final progress = (json['progress_percentage'] as num?)?.toDouble() ??
        (target > 0 ? (completed / target).clamp(0.0, 1.0) : 1.0);

    return HifzPlanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? 'حفظ وتثبيت القرآن',
      surahNumber: (json['surah_number'] as num?)?.toInt() ?? 1,
      surahName: json['surah_name'] as String? ?? 'الفاتحة',
      startAyah: start,
      endAyah: end,
      totalAyahs: total,
      targetRepeats: target,
      completedRepeats: completed,
      progressPercentage: progress,
      selectedSheikhId: json['selected_sheikh_id'] as String? ?? 'minshawy',
      echoPauseEnabled: json['echo_pause_enabled'] as bool? ?? true,
      echoPauseSeconds: (json['echo_pause_seconds'] as num?)?.toInt() ?? 3,
      status: json['status'] as String? ?? 'in_progress',
      masteryScore: (json['mastery_score'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      lastPracticedAt: json['last_practiced_at'] != null
          ? DateTime.tryParse(json['last_practiced_at'].toString())
          : null,
      nextReviewAt: json['next_review_at'] != null
          ? DateTime.tryParse(json['next_review_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'surah_number': surahNumber,
      'surah_name': surahName,
      'start_ayah': startAyah,
      'end_ayah': endAyah,
      'total_ayahs': totalAyahs,
      'target_repeats': targetRepeats,
      'completed_repeats': completedRepeats,
      'progress_percentage': progressPercentage,
      'selected_sheikh_id': selectedSheikhId,
      'echo_pause_enabled': echoPauseEnabled,
      'echo_pause_seconds': echoPauseSeconds,
      'status': status,
      'mastery_score': masteryScore,
      'is_active': isActive,
      'last_practiced_at': lastPracticedAt?.toIso8601String(),
      'next_review_at': nextReviewAt?.toIso8601String(),
    };
  }

  factory HifzPlanModel.fromEntity(HifzPlanEntity entity) {
    return HifzPlanModel(
      id: entity.id,
      title: entity.title,
      surahNumber: entity.surahNumber,
      surahName: entity.surahName,
      startAyah: entity.startAyah,
      endAyah: entity.endAyah,
      totalAyahs: entity.totalAyahs,
      targetRepeats: entity.targetRepeats,
      completedRepeats: entity.completedRepeats,
      progressPercentage: entity.progressPercentage,
      selectedSheikhId: entity.selectedSheikhId,
      echoPauseEnabled: entity.echoPauseEnabled,
      echoPauseSeconds: entity.echoPauseSeconds,
      status: entity.status,
      masteryScore: entity.masteryScore,
      isActive: entity.isActive,
      lastPracticedAt: entity.lastPracticedAt,
      nextReviewAt: entity.nextReviewAt,
    );
  }
}
