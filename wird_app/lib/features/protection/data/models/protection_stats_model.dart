import '../../domain/entities/protection_stats_entity.dart';

class ProtectionStatsModel extends ProtectionStatsEntity {
  const ProtectionStatsModel({
    super.totalWebBlocks,
    super.totalAppBlocks,
    super.completedReminders,
    super.streakDays,
    super.lastActiveDate,
    super.dailyWebBlocks,
    super.dailyAppBlocks,
    super.dailyVictories,
  });

  factory ProtectionStatsModel.fromJson(Map<String, dynamic> json) {
    Map<String, int> parseMap(dynamic source) {
      if (source is Map) {
        return source.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
      }
      return {};
    }

    return ProtectionStatsModel(
      totalWebBlocks: json['totalWebBlocks'] as int? ?? 0,
      totalAppBlocks: json['totalAppBlocks'] as int? ?? 0,
      completedReminders: json['completedReminders'] as int? ?? 0,
      streakDays: json['streakDays'] as int? ?? 0,
      lastActiveDate: json['lastActiveDate'] as String? ?? '',
      dailyWebBlocks: parseMap(json['dailyWebBlocks']),
      dailyAppBlocks: parseMap(json['dailyAppBlocks']),
      dailyVictories: parseMap(json['dailyVictories']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalWebBlocks': totalWebBlocks,
      'totalAppBlocks': totalAppBlocks,
      'completedReminders': completedReminders,
      'streakDays': streakDays,
      'lastActiveDate': lastActiveDate,
      'dailyWebBlocks': dailyWebBlocks,
      'dailyAppBlocks': dailyAppBlocks,
      'dailyVictories': dailyVictories,
    };
  }

  factory ProtectionStatsModel.fromEntity(ProtectionStatsEntity entity) {
    return ProtectionStatsModel(
      totalWebBlocks: entity.totalWebBlocks,
      totalAppBlocks: entity.totalAppBlocks,
      completedReminders: entity.completedReminders,
      streakDays: entity.streakDays,
      lastActiveDate: entity.lastActiveDate,
      dailyWebBlocks: entity.dailyWebBlocks,
      dailyAppBlocks: entity.dailyAppBlocks,
      dailyVictories: entity.dailyVictories,
    );
  }
}
