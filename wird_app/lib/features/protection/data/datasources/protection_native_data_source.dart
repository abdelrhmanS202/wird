import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import '../models/blocked_app_model.dart';

abstract class ProtectionNativeDataSource {
  Future<Map<String, bool>> checkPermissions();
  Future<bool> startVpnService({
    required String dnsProvider,
    required List<String> blockedKeywords,
    required List<String> blackholeApps,
    List<String>? blockedDomains,
  });
  Future<bool> stopVpnService();
  Future<bool> isVpnRunning();

  Future<bool> startAppGuard({
    required List<String> blockedPackages,
    List<String>? temptationPackages,
    List<String>? blockedKeywords,
    List<String>? blockedDomains,
  });
  Future<bool> stopAppGuard();
  Future<bool> isAppGuardRunning();

  Future<bool> syncProtectionConfig({
    required List<String> blockedPackages,
    required List<String> temptationPackages,
    required List<String> blockedDomains,
    required List<String> blockedKeywords,
  });

  Future<bool> requestVpnPermission();
  Future<bool> requestMicrophonePermission();

  Future<List<BlockedAppModel>> getInstalledApps();
  Future<void> triggerTestReminder();

  Future<void> openAccessibilitySettings();
  Future<void> openOverlaySettings();
  Future<void> openUsageStatsSettings();
}

class ProtectionNativeDataSourceImpl implements ProtectionNativeDataSource {
  static const MethodChannel _channel = MethodChannel('com.wird.app/protection');

  @override
  Future<Map<String, bool>> checkPermissions() async {
    if (!Platform.isAndroid) {
      return {
        'vpnPrepared': true,
        'accessibility': true,
        'usageStats': true,
        'overlay': true,
        'microphone': true,
        'isVpnRunning': false,
        'isAppGuardRunning': false,
      };
    }

    try {
      final res = await _channel.invokeMethod<Map>('checkPermissions');
      if (res != null) {
        return res.map((key, value) => MapEntry(key.toString(), value == true));
      }
    } catch (_) {}

    return {
      'vpnPrepared': false,
      'accessibility': false,
      'usageStats': false,
      'overlay': false,
      'microphone': false,
      'isVpnRunning': false,
      'isAppGuardRunning': false,
    };
  }

  @override
  Future<bool> startVpnService({
    required String dnsProvider,
    required List<String> blockedKeywords,
    required List<String> blackholeApps,
    List<String>? blockedDomains,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('startVpnService', {
        'dnsProvider': dnsProvider,
        'blockedKeywords': blockedKeywords,
        'blockedDomains': blockedDomains ?? [],
        'blackholeApps': blackholeApps,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> stopVpnService() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('stopVpnService');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isVpnRunning() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('isVpnRunning');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> startAppGuard({
    required List<String> blockedPackages,
    List<String>? temptationPackages,
    List<String>? blockedKeywords,
    List<String>? blockedDomains,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('startAppGuard', {
        'blockedPackages': blockedPackages,
        'temptationPackages': temptationPackages ?? [],
        'blockedKeywords': blockedKeywords ?? [],
        'blockedDomains': blockedDomains ?? [],
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> syncProtectionConfig({
    required List<String> blockedPackages,
    required List<String> temptationPackages,
    required List<String> blockedDomains,
    required List<String> blockedKeywords,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('syncProtectionConfig', {
        'blockedPackages': blockedPackages,
        'temptationPackages': temptationPackages,
        'blockedDomains': blockedDomains,
        'blockedKeywords': blockedKeywords,
      });
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestVpnPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('requestVpnPermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestMicrophonePermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('requestMicrophonePermission');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> stopAppGuard() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('stopAppGuard');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isAppGuardRunning() async {
    if (!Platform.isAndroid) return false;
    try {
      final res = await _channel.invokeMethod<bool>('isAppGuardRunning');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<BlockedAppModel>> getInstalledApps() async {
    if (!Platform.isAndroid) return [];
    try {
      final List<dynamic>? rawList = await _channel.invokeMethod<List<dynamic>>('getInstalledApps');
      if (rawList != null) {
        return rawList.map((item) {
          final map = item as Map<dynamic, dynamic>;
          Uint8List? icon;
          if (map['iconBase64'] != null && (map['iconBase64'] as String).isNotEmpty) {
            try {
              icon = base64Decode(map['iconBase64'] as String);
            } catch (_) {}
          }
          return BlockedAppModel(
            packageName: map['packageName']?.toString() ?? '',
            appName: map['appName']?.toString() ?? '',
            iconBytes: icon,
            isBlocked: false,
            category: map['category']?.toString() ?? 'other',
          );
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  @override
  Future<void> triggerTestReminder() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('triggerTestReminder');
    } catch (_) {}
  }

  @override
  Future<void> openAccessibilitySettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  @override
  Future<void> openOverlaySettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  @override
  Future<void> openUsageStatsSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openUsageStatsSettings');
    } catch (_) {}
  }
}
