import 'package:equatable/equatable.dart';

class ProtectionStatsEntity extends Equatable {
  final int totalWebBlocks;
  final int totalAppBlocks;
  final int completedReminders;
  final int streakDays;
  final String lastActiveDate; // 'YYYY-MM-DD'
  final Map<String, int> dailyWebBlocks;
  final Map<String, int> dailyAppBlocks;
  final Map<String, int> dailyVictories;

  const ProtectionStatsEntity({
    this.totalWebBlocks = 0,
    this.totalAppBlocks = 0,
    this.completedReminders = 0,
    this.streakDays = 0,
    this.lastActiveDate = '',
    this.dailyWebBlocks = const {},
    this.dailyAppBlocks = const {},
    this.dailyVictories = const {},
  });

  ProtectionStatsEntity copyWith({
    int? totalWebBlocks,
    int? totalAppBlocks,
    int? completedReminders,
    int? streakDays,
    String? lastActiveDate,
    Map<String, int>? dailyWebBlocks,
    Map<String, int>? dailyAppBlocks,
    Map<String, int>? dailyVictories,
  }) {
    return ProtectionStatsEntity(
      totalWebBlocks: totalWebBlocks ?? this.totalWebBlocks,
      totalAppBlocks: totalAppBlocks ?? this.totalAppBlocks,
      completedReminders: completedReminders ?? this.completedReminders,
      streakDays: streakDays ?? this.streakDays,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      dailyWebBlocks: dailyWebBlocks ?? this.dailyWebBlocks,
      dailyAppBlocks: dailyAppBlocks ?? this.dailyAppBlocks,
      dailyVictories: dailyVictories ?? this.dailyVictories,
    );
  }

  @override
  List<Object?> get props => [
        totalWebBlocks,
        totalAppBlocks,
        completedReminders,
        streakDays,
        lastActiveDate,
        dailyWebBlocks,
        dailyAppBlocks,
        dailyVictories,
      ];
}
