import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../domain/entities/protection_settings_entity.dart';
import '../../domain/entities/blocked_app_entity.dart';
import '../../domain/entities/protection_stats_entity.dart';
import '../../domain/repositories/protection_repository.dart';
import '../datasources/protection_local_data_source.dart';
import '../datasources/protection_native_data_source.dart';
import '../datasources/protection_remote_data_source.dart';
import '../models/protection_settings_model.dart';
import '../models/blocked_app_model.dart';

class ProtectionRepositoryImpl implements ProtectionRepository {
  final ProtectionLocalDataSource localDataSource;
  final ProtectionNativeDataSource nativeDataSource;
  final ProtectionRemoteDataSource? remoteDataSource;

  ProtectionRepositoryImpl({
    required this.localDataSource,
    required this.nativeDataSource,
    this.remoteDataSource,
  });

  @override
  Future<Either<Failure, ProtectionSettingsEntity>> getSettings() async {
    try {
      final local = await localDataSource.getSettings();

      // Background / online attempt to refresh from backend
      if (remoteDataSource != null) {
        try {
          final remote = await remoteDataSource!.getSettings();
          await localDataSource.saveSettings(remote);
          await _syncToNative(remote);
          return Right(remote);
        } catch (_) {
          // If offline or network error, return local
        }
      }

      return Right(local);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveSettings(ProtectionSettingsEntity settings) async {
    try {
      final model = ProtectionSettingsModel.fromEntity(settings);
      await localDataSource.saveSettings(model);

      // Synchronize with native services (App Guard, VPN, Social Media Guard, Prayer Guard)
      await _syncToNative(settings);

      // Sync to Remote Backend if available (offline-first)
      if (remoteDataSource != null) {
        try {
          await remoteDataSource!.updateSettings(model);
        } catch (_) {}
      }

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  Future<void> _syncToNative(ProtectionSettingsEntity settings) async {
    final defaultKeywords = await localDataSource.getBlockedKeywords();
    final blockedApps = await localDataSource.getBlockedApps();

    // 1. Gather Temptation Apps packages, domains, and keywords
    final temptationPackages = settings.temptationApps
        .where((a) => a.isBlocked)
        .map((a) => a.packageName)
        .toList();

    final Set<String> allDomains = {
      ...settings.customWebsites,
      for (var app in settings.temptationApps)
        if (app.isBlocked) ...app.associatedDomains,
    };

    final Set<String> allKeywords = {
      ...defaultKeywords,
      ...settings.customKeywords,
      for (var app in settings.temptationApps)
        if (app.isBlocked) ...app.associatedKeywords,
    };

    final blockedLaunchPackages = {
      ...blockedApps.where((a) => a.isBlocked && a.blockLaunch).map((a) => a.packageName),
      ...temptationPackages,
    }.toList();

    final blackholeApps = {
      ...blockedApps.where((a) => a.isBlocked && a.blockInternetOnly).map((a) => a.packageName),
      ...temptationPackages,
    }.toList();

    // 2. Sync to App Guard / Accessibility
    if (settings.isAppProtectionEnabled) {
      await nativeDataSource.startAppGuard(
        blockedPackages: blockedLaunchPackages,
        temptationPackages: temptationPackages,
        blockedKeywords: allKeywords.toList(),
        blockedDomains: allDomains.toList(),
      );
    } else {
      await nativeDataSource.stopAppGuard();
    }

    // 3. Sync to VPN (Only start if enabled AND there are specific apps to blackhole)
    if (settings.isWebProtectionEnabled && blackholeApps.isNotEmpty) {
      await nativeDataSource.startVpnService(
        dnsProvider: settings.preferredDnsProvider,
        blockedKeywords: allKeywords.toList(),
        blackholeApps: blackholeApps,
        blockedDomains: allDomains.toList(),
      );
    } else {
      await nativeDataSource.stopVpnService();
    }

    // 4. Sync native config across services
    await nativeDataSource.syncProtectionConfig(
      blockedPackages: blockedLaunchPackages,
      temptationPackages: temptationPackages,
      blockedDomains: allDomains.toList(),
      blockedKeywords: allKeywords.toList(),
    );

    // 5. Sync Social Guard (Prayer & Wird blocking, Temptation Apps background guard)
    try {
      await PermissionManagerService.instance.updateSocialGuardConfig(
        blockDuringWird: settings.blockSocialDuringWird,
        blockDuringPrayer: settings.blockSocialDuringPrayer,
        reminderIntervalMinutes: settings.socialReminderIntervalMinutes,
      );
      // Ensure SocialMediaGuardService is running in background to catch temptation apps and prayer blocks
      await PermissionManagerService.instance.autoStartGuardIfPermitted();
    } catch (_) {}
  }

  @override
  Future<Either<Failure, List<BlockedAppEntity>>> getInstalledApps() async {
    try {
      final installedFromOs = await nativeDataSource.getInstalledApps();
      final savedBlocked = await localDataSource.getBlockedApps();
      final savedMap = {for (var app in savedBlocked) app.packageName: app};

      if (installedFromOs.isEmpty) {
        return Right(savedBlocked);
      }

      final merged = installedFromOs.map((installed) {
        final saved = savedMap[installed.packageName];
        if (saved != null) {
          return installed.copyWith(
            isBlocked: saved.isBlocked,
            blockInternetOnly: saved.blockInternetOnly,
            blockLaunch: saved.blockLaunch,
            blockedUntil: saved.blockedUntil,
          );
        }
        return installed;
      }).toList();

      merged.sort((a, b) {
        if (a.isBlocked && !b.isBlocked) return -1;
        if (!a.isBlocked && b.isBlocked) return 1;
        return a.appName.compareTo(b.appName);
      });

      return Right(merged);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<BlockedAppEntity>>> getBlockedApps() async {
    try {
      final list = await localDataSource.getBlockedApps();
      return Right(list);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateBlockedApps(List<BlockedAppEntity> apps) async {
    try {
      final models = apps.map((e) => BlockedAppModel.fromEntity(e)).toList();
      await localDataSource.saveBlockedApps(models);

      final settings = await localDataSource.getSettings();
      await _syncToNative(settings);

      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ProtectionStatsEntity>> getStats() async {
    try {
      final stats = await localDataSource.getStats();
      return Right(stats);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> recordWebBlock() async {
    try {
      await localDataSource.recordWebBlock();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> recordAppBlock(String packageName) async {
    try {
      await localDataSource.recordAppBlock(packageName);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> recordSpiritualVictory() async {
    try {
      await localDataSource.recordSpiritualVictory();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Map<String, bool>>> checkSystemPermissions() async {
    try {
      final permissions = await nativeDataSource.checkPermissions();
      return Right(permissions);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> startVpnProtection() async {
    try {
      final settings = await localDataSource.getSettings();
      final updated = settings.copyWith(isWebProtectionEnabled: true);
      await localDataSource.saveSettings(ProtectionSettingsModel.fromEntity(updated));
      await _syncToNative(updated);

      final res = await nativeDataSource.isVpnRunning();
      return Right(res);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> stopVpnProtection() async {
    try {
      final res = await nativeDataSource.stopVpnService();
      if (res) {
        final settings = await localDataSource.getSettings();
        final updated = settings.copyWith(isWebProtectionEnabled: false);
        await localDataSource.saveSettings(ProtectionSettingsModel.fromEntity(updated));
      }
      return Right(res);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> startAppMonitoring() async {
    try {
      final settings = await localDataSource.getSettings();
      final updated = settings.copyWith(isAppProtectionEnabled: true);
      await localDataSource.saveSettings(ProtectionSettingsModel.fromEntity(updated));
      await _syncToNative(updated);

      final res = await nativeDataSource.isAppGuardRunning();
      return Right(res);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> stopAppMonitoring() async {
    try {
      final res = await nativeDataSource.stopAppGuard();
      if (res) {
        final settings = await localDataSource.getSettings();
        final updated = settings.copyWith(isAppProtectionEnabled: false);
        await localDataSource.saveSettings(ProtectionSettingsModel.fromEntity(updated));
      }
      return Right(res);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> requestVpnPermission() async {
    try {
      final res = await nativeDataSource.requestVpnPermission();
      return Right(res);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> requestMicrophonePermission() async {
    try {
      final res = await nativeDataSource.requestMicrophonePermission();
      return Right(res);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> openAccessibilitySettings() async {
    try {
      await nativeDataSource.openAccessibilitySettings();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> triggerTestReminder() async {
    try {
      await nativeDataSource.triggerTestReminder();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
