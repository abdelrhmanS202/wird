import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/temptation_app_entity.dart';
import '../../domain/usecases/protection_usecases.dart';
import 'protection_state.dart';

class ProtectionCubit extends Cubit<ProtectionState> {
  final GetProtectionSettingsUseCase getSettingsUseCase;
  final SaveProtectionSettingsUseCase saveSettingsUseCase;
  final GetInstalledAppsUseCase getInstalledAppsUseCase;
  final UpdateBlockedAppsUseCase updateBlockedAppsUseCase;
  final GetProtectionStatsUseCase getStatsUseCase;
  final RecordWebBlockUseCase recordWebBlockUseCase;
  final RecordAppBlockUseCase recordAppBlockUseCase;
  final RecordSpiritualVictoryUseCase recordSpiritualVictoryUseCase;
  final CheckProtectionPermissionsUseCase checkPermissionsUseCase;
  final StartVpnProtectionUseCase startVpnUseCase;
  final StopVpnProtectionUseCase stopVpnUseCase;
  final StartAppMonitoringUseCase startAppMonitoringUseCase;
  final StopAppMonitoringUseCase stopAppMonitoringUseCase;
  final TriggerTestReminderUseCase triggerTestReminderUseCase;
  final RequestVpnPermissionUseCase requestVpnPermissionUseCase;
  final RequestMicrophonePermissionUseCase requestMicrophonePermissionUseCase;
  final OpenAccessibilitySettingsUseCase openAccessibilitySettingsUseCase;

  ProtectionCubit({
    required this.getSettingsUseCase,
    required this.saveSettingsUseCase,
    required this.getInstalledAppsUseCase,
    required this.updateBlockedAppsUseCase,
    required this.getStatsUseCase,
    required this.recordWebBlockUseCase,
    required this.recordAppBlockUseCase,
    required this.recordSpiritualVictoryUseCase,
    required this.checkPermissionsUseCase,
    required this.startVpnUseCase,
    required this.stopVpnUseCase,
    required this.startAppMonitoringUseCase,
    required this.stopAppMonitoringUseCase,
    required this.triggerTestReminderUseCase,
    required this.requestVpnPermissionUseCase,
    required this.requestMicrophonePermissionUseCase,
    required this.openAccessibilitySettingsUseCase,
  }) : super(ProtectionInitial());

  Future<void> loadProtectionData() async {
    if (isClosed) return;
    emit(ProtectionLoading());

    final settingsResult = await getSettingsUseCase(NoParams());
    final statsResult = await getStatsUseCase(NoParams());
    final appsResult = await getInstalledAppsUseCase(NoParams());
    final permissionsResult = await checkPermissionsUseCase(NoParams());
    if (isClosed) return;

    settingsResult.fold(
      (failure) {
        if (!isClosed) emit(ProtectionError(failure.message));
      },
      (settings) {
        statsResult.fold(
          (failure) {
            if (!isClosed) emit(ProtectionError(failure.message));
          },
          (stats) {
            final apps = appsResult.getOrElse(() => []);
            final permissions = permissionsResult.getOrElse(() => {});

            final isVpnActive = permissions['isVpnRunning'] == true;
            final isAppGuardActive = permissions['isAppGuardRunning'] == true;

            if (!isClosed) {
              emit(ProtectionLoaded(
                settings: settings,
                stats: stats,
                installedApps: apps,
                permissions: permissions,
                isVpnActive: isVpnActive,
                isAppGuardActive: isAppGuardActive,
              ));
            }
          },
        );
      },
    );
  }

  Future<void> toggleWebProtection(bool enabled) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    if (enabled) {
      final res = await startVpnUseCase(NoParams());
      if (isClosed) return;
      res.fold(
        (failure) {
          if (!isClosed) emit(currentState.copyWith(errorMessage: failure.message));
        },
        (success) {
          final updated = currentState.settings.copyWith(isWebProtectionEnabled: true);
          saveSettingsUseCase(updated);
          if (!isClosed) {
            emit(currentState.copyWith(
              settings: updated,
              isVpnActive: success,
              errorMessage: null,
            ));
          }
        },
      );
    } else {
      final res = await stopVpnUseCase(NoParams());
      if (isClosed) return;
      res.fold(
        (failure) {
          if (!isClosed) emit(currentState.copyWith(errorMessage: failure.message));
        },
        (success) {
          final updated = currentState.settings.copyWith(isWebProtectionEnabled: false);
          saveSettingsUseCase(updated);
          if (!isClosed) {
            emit(currentState.copyWith(
              settings: updated,
              isVpnActive: false,
              errorMessage: null,
            ));
          }
        },
      );
    }
  }

  Future<void> toggleAppProtection(bool enabled) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    if (enabled) {
      final res = await startAppMonitoringUseCase(NoParams());
      if (isClosed) return;
      res.fold(
        (failure) {
          if (!isClosed) emit(currentState.copyWith(errorMessage: failure.message));
        },
        (success) {
          final updated = currentState.settings.copyWith(isAppProtectionEnabled: true);
          saveSettingsUseCase(updated);
          if (!isClosed) {
            emit(currentState.copyWith(
              settings: updated,
              isAppGuardActive: success,
              errorMessage: null,
            ));
          }
        },
      );
    } else {
      final res = await stopAppMonitoringUseCase(NoParams());
      if (isClosed) return;
      res.fold(
        (failure) {
          if (!isClosed) emit(currentState.copyWith(errorMessage: failure.message));
        },
        (success) {
          final updated = currentState.settings.copyWith(isAppProtectionEnabled: false);
          saveSettingsUseCase(updated);
          if (!isClosed) {
            emit(currentState.copyWith(
              settings: updated,
              isAppGuardActive: false,
              errorMessage: null,
            ));
          }
        },
      );
    }
  }

  Future<void> toggleKeywordFiltering(bool enabled) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updated = currentState.settings.copyWith(isKeywordFilteringEnabled: enabled);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> setBlockDuration(int minutes) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updated = currentState.settings.copyWith(blockDurationMinutes: minutes);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> toggleBlockSocialDuringWird(bool enabled) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updated = currentState.settings.copyWith(blockSocialDuringWird: enabled);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> toggleBlockSocialDuringPrayer(bool enabled) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updated = currentState.settings.copyWith(blockSocialDuringPrayer: enabled);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> setPrayerBlockDuration(int minutes) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updated = currentState.settings.copyWith(prayerBlockDurationMinutes: minutes);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> addTemptationApp(TemptationAppEntity app) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final currentList = currentState.settings.temptationApps.where((a) => a.packageName != app.packageName).toList();
    currentList.add(app);

    final updatedInstalled = currentState.installedApps.map((a) {
      if (a.packageName == app.packageName) {
        return a.copyWith(isBlocked: true, blockLaunch: true);
      }
      return a;
    }).toList();

    // Auto-sync domains and keywords so they appear in websites/search protection
    final updatedWebsites = Set<String>.from(currentState.settings.customWebsites)
      ..addAll(app.associatedDomains);
    final updatedKeywords = Set<String>.from(currentState.settings.customKeywords)
      ..addAll(app.associatedKeywords);

    final updatedSettings = currentState.settings.copyWith(
      temptationApps: currentList,
      customWebsites: updatedWebsites.toList(),
      customKeywords: updatedKeywords.toList(),
    );
    await updateBlockedAppsUseCase(updatedInstalled);
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings, installedApps: updatedInstalled));
  }

  Future<void> removeTemptationApp(String packageName) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final removedApps = currentState.settings.temptationApps
        .where((a) => a.packageName == packageName)
        .toList();
    final remainingApps = currentState.settings.temptationApps
        .where((a) => a.packageName != packageName)
        .toList();

    final retainedDomains = <String>{
      for (final a in remainingApps) ...a.associatedDomains,
    };
    final retainedKeywords = <String>{
      for (final a in remainingApps) ...a.associatedKeywords,
    };

    final domainsToRemove = <String>{
      for (final a in removedApps) ...a.associatedDomains,
    }..removeAll(retainedDomains);
    final keywordsToRemove = <String>{
      for (final a in removedApps) ...a.associatedKeywords,
    }..removeAll(retainedKeywords);

    final updatedWebsites = currentState.settings.customWebsites
        .where((w) => !domainsToRemove.contains(w))
        .toList();
    final updatedKeywords = currentState.settings.customKeywords
        .where((k) => !keywordsToRemove.contains(k))
        .toList();

    final updatedInstalled = currentState.installedApps.map((a) {
      if (a.packageName == packageName) {
        return a.copyWith(isBlocked: false, blockLaunch: false);
      }
      return a;
    }).toList();

    final updatedSettings = currentState.settings.copyWith(
      temptationApps: remainingApps,
      customWebsites: updatedWebsites,
      customKeywords: updatedKeywords,
    );
    await updateBlockedAppsUseCase(updatedInstalled);
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings, installedApps: updatedInstalled));
  }

  Future<void> toggleTemptationApp(String packageName) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final currentList = currentState.settings.temptationApps.map((a) {
      if (a.packageName == packageName) {
        return a.copyWith(isBlocked: !a.isBlocked);
      }
      return a;
    }).toList();

    final updatedSettings = currentState.settings.copyWith(temptationApps: currentList);
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings));
  }

  Future<void> addCustomWebsite(String website) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    var raw = website.trim().toLowerCase()
        .replaceAll(RegExp(r'^https?:\/\/'), '')
        .replaceAll(RegExp(r'^www\.'), '')
        .split('/')[0]
        .split('?')[0]
        .split('#')[0]
        .trim();
    if (raw.isEmpty) return;

    final newDomains = <String>{raw};
    final newKeywords = <String>{};

    if (raw == 'twitter.com' || raw == 'x.com') {
      newDomains.addAll(['twitter.com', 'x.com', 't.co', 'mobile.twitter.com']);
      newKeywords.addAll(['twitter', 'تويتر', 'x.com', 'منصة إكس', 'منصة x']);
    } else if (raw == 'reddit.com' || raw == 'redd.it') {
      newDomains.addAll(['reddit.com', 'redd.it', 'old.reddit.com']);
      newKeywords.addAll(['reddit', 'ريديت']);
    } else if (raw == 'tiktok.com') {
      newDomains.addAll(['tiktok.com', 'vt.tiktok.com']);
      newKeywords.addAll(['tiktok', 'تيك توك']);
    }

    final websitesSet = Set<String>.from(currentState.settings.customWebsites)..addAll(newDomains);
    final keywordsSet = Set<String>.from(currentState.settings.customKeywords)..addAll(newKeywords);

    final updatedSettings = currentState.settings.copyWith(
      customWebsites: websitesSet.toList(),
      customKeywords: keywordsSet.toList(),
    );
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings));
  }

  Future<void> removeCustomWebsite(String website) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final set = Set<String>.from(currentState.settings.customWebsites)..remove(website);
    final updatedSettings = currentState.settings.copyWith(customWebsites: set.toList());
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings));
  }

  Future<void> addCustomKeyword(String keyword) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final clean = keyword.trim();
    if (clean.isEmpty) return;

    final set = Set<String>.from(currentState.settings.customKeywords)..add(clean);
    final updatedSettings = currentState.settings.copyWith(customKeywords: set.toList());
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings));
  }

  Future<void> removeCustomKeyword(String keyword) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final set = Set<String>.from(currentState.settings.customKeywords)..remove(keyword);
    final updatedSettings = currentState.settings.copyWith(customKeywords: set.toList());
    await saveSettingsUseCase(updatedSettings);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updatedSettings));
  }

  Future<void> setSocialReminderInterval(int minutes) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final clamped = minutes.clamp(1, 40);
    final updated = currentState.settings.copyWith(socialReminderIntervalMinutes: clamped);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> setPreferredDns(String provider) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updated = currentState.settings.copyWith(preferredDnsProvider: provider);
    await saveSettingsUseCase(updated);
    if (isClosed) return;
    emit(currentState.copyWith(settings: updated));
  }

  Future<void> toggleAppBlock(String packageName) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updatedApps = currentState.installedApps.map((app) {
      if (app.packageName == packageName) {
        return app.copyWith(isBlocked: !app.isBlocked);
      }
      return app;
    }).toList();

    await updateBlockedAppsUseCase(updatedApps);
    if (isClosed) return;
    emit(currentState.copyWith(installedApps: updatedApps));
  }

  Future<void> toggleAppInternetOnly(String packageName) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final updatedApps = currentState.installedApps.map((app) {
      if (app.packageName == packageName) {
        return app.copyWith(blockInternetOnly: !app.blockInternetOnly);
      }
      return app;
    }).toList();

    await updateBlockedAppsUseCase(updatedApps);
    if (isClosed) return;
    emit(currentState.copyWith(installedApps: updatedApps));
  }

  Future<void> setAppBlockDuration(String packageName, int minutes) async {
    final currentState = state;
    if (currentState is! ProtectionLoaded) return;

    final blockedUntil = minutes > 0 ? DateTime.now().add(Duration(minutes: minutes)) : null;

    final updatedApps = currentState.installedApps.map((app) {
      if (app.packageName == packageName) {
        return app.copyWith(
          isBlocked: true,
          blockedUntil: blockedUntil,
          clearBlockedUntil: minutes <= 0,
        );
      }
      return app;
    }).toList();

    await updateBlockedAppsUseCase(updatedApps);
    if (isClosed) return;
    final latestState = state;
    if (latestState is ProtectionLoaded) {
      emit(latestState.copyWith(installedApps: updatedApps));
    }
  }

  Future<void> recordWebBlock() async {
    await recordWebBlockUseCase(NoParams());
    final statsRes = await getStatsUseCase(NoParams());
    if (isClosed) return;
    statsRes.fold((_) {}, (stats) {
      final current = state;
      if (current is ProtectionLoaded && !isClosed) {
        emit(current.copyWith(stats: stats));
      }
    });
  }

  Future<void> recordAppBlock(String packageName) async {
    await recordAppBlockUseCase(packageName);
    final statsRes = await getStatsUseCase(NoParams());
    if (isClosed) return;
    statsRes.fold((_) {}, (stats) {
      final current = state;
      if (current is ProtectionLoaded && !isClosed) {
        emit(current.copyWith(stats: stats));
      }
    });
  }

  Future<void> recordSpiritualVictory() async {
    await recordSpiritualVictoryUseCase(NoParams());
    final statsRes = await getStatsUseCase(NoParams());
    if (isClosed) return;
    statsRes.fold((_) {}, (stats) {
      final current = state;
      if (current is ProtectionLoaded && !isClosed) {
        emit(current.copyWith(stats: stats));
      }
    });
  }

  Future<void> triggerTestReminder() async {
    final current = state;
    if (current is! ProtectionLoaded || isClosed) return;

    emit(current.copyWith(isTestingReminder: true));
    await triggerTestReminderUseCase(NoParams());
    if (isClosed) return;
    final latest = state;
    if (latest is ProtectionLoaded) {
      emit(latest.copyWith(isTestingReminder: false));
    }
  }

  Future<bool> requestVpnPermission() async {
    final res = await requestVpnPermissionUseCase(NoParams());
    return res.fold((_) => false, (granted) {
      refreshPermissions();
      return granted;
    });
  }

  Future<bool> requestMicrophonePermission() async {
    final res = await requestMicrophonePermissionUseCase(NoParams());
    return res.fold((_) => false, (granted) {
      refreshPermissions();
      return granted;
    });
  }

  Future<void> openAccessibilitySettings() async {
    await openAccessibilitySettingsUseCase(NoParams());
  }

  Future<void> refreshPermissions() async {
    final current = state;
    if (current is! ProtectionLoaded) return;

    final res = await checkPermissionsUseCase(NoParams());
    if (isClosed) return;
    res.fold((_) {}, (perms) {
      final latest = state;
      if (latest is ProtectionLoaded && !isClosed) {
        emit(latest.copyWith(
          permissions: perms,
          isVpnActive: perms['isVpnRunning'] == true,
          isAppGuardActive: perms['isAppGuardRunning'] == true,
        ));
      }
    });
  }
}
