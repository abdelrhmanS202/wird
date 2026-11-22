import 'package:equatable/equatable.dart';
import '../../domain/entities/protection_settings_entity.dart';
import '../../domain/entities/blocked_app_entity.dart';
import '../../domain/entities/protection_stats_entity.dart';

abstract class ProtectionState extends Equatable {
  const ProtectionState();

  @override
  List<Object?> get props => [];
}

class ProtectionInitial extends ProtectionState {}

class ProtectionLoading extends ProtectionState {}

class ProtectionLoaded extends ProtectionState {
  final ProtectionSettingsEntity settings;
  final ProtectionStatsEntity stats;
  final List<BlockedAppEntity> installedApps;
  final Map<String, bool> permissions;
  final bool isVpnActive;
  final bool isAppGuardActive;
  final bool isTestingReminder;
  final String? errorMessage;

  const ProtectionLoaded({
    required this.settings,
    required this.stats,
    required this.installedApps,
    required this.permissions,
    this.isVpnActive = false,
    this.isAppGuardActive = false,
    this.isTestingReminder = false,
    this.errorMessage,
  });

  bool get isOverallProtected => isVpnActive || isAppGuardActive;

  int get blockedAppsCount => installedApps.where((a) => a.isBlocked).length;

  ProtectionLoaded copyWith({
    ProtectionSettingsEntity? settings,
    ProtectionStatsEntity? stats,
    List<BlockedAppEntity>? installedApps,
    Map<String, bool>? permissions,
    bool? isVpnActive,
    bool? isAppGuardActive,
    bool? isTestingReminder,
    String? errorMessage,
  }) {
    return ProtectionLoaded(
      settings: settings ?? this.settings,
      stats: stats ?? this.stats,
      installedApps: installedApps ?? this.installedApps,
      permissions: permissions ?? this.permissions,
      isVpnActive: isVpnActive ?? this.isVpnActive,
      isAppGuardActive: isAppGuardActive ?? this.isAppGuardActive,
      isTestingReminder: isTestingReminder ?? this.isTestingReminder,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        settings,
        stats,
        installedApps,
        permissions,
        isVpnActive,
        isAppGuardActive,
        isTestingReminder,
        errorMessage,
      ];
}

class ProtectionError extends ProtectionState {
  final String message;
  const ProtectionError(this.message);

  @override
  List<Object?> get props => [message];
}
