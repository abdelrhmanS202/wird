import 'package:equatable/equatable.dart';

class KhatmahEntity extends Equatable {
  final int id;
  final String? title;
  final int targetDays;
  final int startPage;
  final int currentPage;
  final int dailyTargetPages;
  final DateTime startDate;
  final DateTime expectedEndDate;
  final bool isCompleted;
  final bool isActive;
  final int bonusPages;

  const KhatmahEntity({
    required this.id,
    this.title,
    required this.targetDays,
    required this.startPage,
    required this.currentPage,
    required this.dailyTargetPages,
    required this.startDate,
    required this.expectedEndDate,
    required this.isCompleted,
    this.isActive = true,
    this.bonusPages = 0,
  });

  String get displayTitle =>
      (title != null && title!.trim().isNotEmpty) ? title! : 'ختمة الـ $targetDays يوماً';

  // Calculate today's target range
  int get todayStartPage => currentPage;
  int get todayEndPage => (currentPage + dailyTargetPages - 1).clamp(1, 604);

  // Completion percentage taking startPage into account
  double get progressPercentage {
    if (isCompleted) return 1.0;
    final totalToRead = (604 - startPage + 1).clamp(1, 604);
    final readSoFar = (currentPage - startPage).clamp(0, totalToRead);
    return (readSoFar / totalToRead).clamp(0.0, 1.0);
  }

  // Pages remaining
  int get remainingPages => isCompleted ? 0 : (604 - currentPage + 1).clamp(0, 604);

  @override
  List<Object?> get props => [
        id,
        title,
        targetDays,
        startPage,
        currentPage,
        dailyTargetPages,
        startDate,
        expectedEndDate,
        isCompleted,
        isActive,
        bonusPages,
      ];
}
