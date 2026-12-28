import 'package:equatable/equatable.dart';

class HifzPlanEntity extends Equatable {
  final int id;
  final String title;
  final int surahNumber;
  final String surahName;
  final int startAyah;
  final int endAyah;
  final int totalAyahs;
  final int targetRepeats;
  final int completedRepeats;
  final double progressPercentage;
  final String selectedSheikhId;
  final bool echoPauseEnabled;
  final int echoPauseSeconds;
  final String status; // 'in_progress', 'completed', 'needs_review'
  final int masteryScore;
  final bool isActive;
  final DateTime? lastPracticedAt;
  final DateTime? nextReviewAt;

  const HifzPlanEntity({
    required this.id,
    required this.title,
    required this.surahNumber,
    required this.surahName,
    required this.startAyah,
    required this.endAyah,
    required this.totalAyahs,
    required this.targetRepeats,
    required this.completedRepeats,
    required this.progressPercentage,
    required this.selectedSheikhId,
    required this.echoPauseEnabled,
    required this.echoPauseSeconds,
    required this.status,
    required this.masteryScore,
    required this.isActive,
    this.lastPracticedAt,
    this.nextReviewAt,
  });

  bool get isCompleted =>
      status == 'completed' || (targetRepeats > 0 && completedRepeats >= targetRepeats);

  String get rangeDescription =>
      'سورة $surahName: من الآية $startAyah إلى الآية $endAyah';

  @override
  List<Object?> get props => [
        id,
        title,
        surahNumber,
        surahName,
        startAyah,
        endAyah,
        totalAyahs,
        targetRepeats,
        completedRepeats,
        progressPercentage,
        selectedSheikhId,
        echoPauseEnabled,
        echoPauseSeconds,
        status,
        masteryScore,
        isActive,
        lastPracticedAt,
        nextReviewAt,
      ];
}
