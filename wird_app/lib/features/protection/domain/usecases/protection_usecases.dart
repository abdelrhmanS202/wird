import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/protection_settings_entity.dart';
import '../entities/blocked_app_entity.dart';
import '../entities/protection_stats_entity.dart';
import '../repositories/protection_repository.dart';

class GetProtectionSettingsUseCase implements UseCase<ProtectionSettingsEntity, NoParams> {
  final ProtectionRepository repository;
  GetProtectionSettingsUseCase(this.repository);

  @override
  Future<Either<Failure, ProtectionSettingsEntity>> call(NoParams params) async {
    return await repository.getSettings();
  }
}

class SaveProtectionSettingsUseCase implements UseCase<void, ProtectionSettingsEntity> {
  final ProtectionRepository repository;
  SaveProtectionSettingsUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(ProtectionSettingsEntity params) async {
    return await repository.saveSettings(params);
  }
}

class GetInstalledAppsUseCase implements UseCase<List<BlockedAppEntity>, NoParams> {
  final ProtectionRepository repository;
  GetInstalledAppsUseCase(this.repository);

  @override
  Future<Either<Failure, List<BlockedAppEntity>>> call(NoParams params) async {
    return await repository.getInstalledApps();
  }
}

class GetBlockedAppsUseCase implements UseCase<List<BlockedAppEntity>, NoParams> {
  final ProtectionRepository repository;
  GetBlockedAppsUseCase(this.repository);

  @override
  Future<Either<Failure, List<BlockedAppEntity>>> call(NoParams params) async {
    return await repository.getBlockedApps();
  }
}

class UpdateBlockedAppsUseCase implements UseCase<void, List<BlockedAppEntity>> {
  final ProtectionRepository repository;
  UpdateBlockedAppsUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(List<BlockedAppEntity> params) async {
    return await repository.updateBlockedApps(params);
  }
}

class GetProtectionStatsUseCase implements UseCase<ProtectionStatsEntity, NoParams> {
  final ProtectionRepository repository;
  GetProtectionStatsUseCase(this.repository);

  @override
  Future<Either<Failure, ProtectionStatsEntity>> call(NoParams params) async {
    return await repository.getStats();
  }
}

class RecordWebBlockUseCase implements UseCase<void, NoParams> {
  final ProtectionRepository repository;
  RecordWebBlockUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    return await repository.recordWebBlock();
  }
}

class RecordAppBlockUseCase implements UseCase<void, String> {
  final ProtectionRepository repository;
  RecordAppBlockUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String packageName) async {
    return await repository.recordAppBlock(packageName);
  }
}

class RecordSpiritualVictoryUseCase implements UseCase<void, NoParams> {
  final ProtectionRepository repository;
  RecordSpiritualVictoryUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    return await repository.recordSpiritualVictory();
  }
}

class CheckProtectionPermissionsUseCase implements UseCase<Map<String, bool>, NoParams> {
  final ProtectionRepository repository;
  CheckProtectionPermissionsUseCase(this.repository);

  @override
  Future<Either<Failure, Map<String, bool>>> call(NoParams params) async {
    return await repository.checkSystemPermissions();
  }
}

class StartVpnProtectionUseCase implements UseCase<bool, NoParams> {
  final ProtectionRepository repository;
  StartVpnProtectionUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.startVpnProtection();
  }
}

class StopVpnProtectionUseCase implements UseCase<bool, NoParams> {
  final ProtectionRepository repository;
  StopVpnProtectionUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.stopVpnProtection();
  }
}

class StartAppMonitoringUseCase implements UseCase<bool, NoParams> {
  final ProtectionRepository repository;
  StartAppMonitoringUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.startAppMonitoring();
  }
}

class StopAppMonitoringUseCase implements UseCase<bool, NoParams> {
  final ProtectionRepository repository;
  StopAppMonitoringUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.stopAppMonitoring();
  }
}

class TriggerTestReminderUseCase implements UseCase<void, NoParams> {
  final ProtectionRepository repository;
  TriggerTestReminderUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    return await repository.triggerTestReminder();
  }
}

class RequestVpnPermissionUseCase implements UseCase<bool, NoParams> {
  final ProtectionRepository repository;
  RequestVpnPermissionUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.requestVpnPermission();
  }
}

class RequestMicrophonePermissionUseCase implements UseCase<bool, NoParams> {
  final ProtectionRepository repository;
  RequestMicrophonePermissionUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(NoParams params) async {
    return await repository.requestMicrophonePermission();
  }
}

class OpenAccessibilitySettingsUseCase implements UseCase<void, NoParams> {
  final ProtectionRepository repository;
  OpenAccessibilitySettingsUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    return await repository.openAccessibilitySettings();
  }
}
