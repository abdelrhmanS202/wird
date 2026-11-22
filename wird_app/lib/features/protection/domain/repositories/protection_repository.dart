import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/protection_settings_entity.dart';
import '../entities/blocked_app_entity.dart';
import '../entities/protection_stats_entity.dart';

abstract class ProtectionRepository {
  Future<Either<Failure, ProtectionSettingsEntity>> getSettings();
  Future<Either<Failure, void>> saveSettings(ProtectionSettingsEntity settings);
  
  Future<Either<Failure, List<BlockedAppEntity>>> getInstalledApps();
  Future<Either<Failure, List<BlockedAppEntity>>> getBlockedApps();
  Future<Either<Failure, void>> updateBlockedApps(List<BlockedAppEntity> apps);
  
  Future<Either<Failure, ProtectionStatsEntity>> getStats();
  Future<Either<Failure, void>> recordWebBlock();
  Future<Either<Failure, void>> recordAppBlock(String packageName);
  Future<Either<Failure, void>> recordSpiritualVictory();
  
  Future<Either<Failure, Map<String, bool>>> checkSystemPermissions();
  Future<Either<Failure, bool>> startVpnProtection();
  Future<Either<Failure, bool>> stopVpnProtection();
  Future<Either<Failure, bool>> startAppMonitoring();
  Future<Either<Failure, bool>> stopAppMonitoring();
  Future<Either<Failure, bool>> requestVpnPermission();
  Future<Either<Failure, bool>> requestMicrophonePermission();
  Future<Either<Failure, void>> openAccessibilitySettings();
  Future<Either<Failure, void>> triggerTestReminder();
}
