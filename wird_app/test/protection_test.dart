import 'package:flutter_test/flutter_test.dart';
import 'package:wird_app/features/protection/data/models/protection_settings_model.dart';
import 'package:wird_app/features/protection/data/models/blocked_app_model.dart';
import 'package:wird_app/features/protection/data/models/protection_stats_model.dart';
import 'package:wird_app/features/protection/domain/entities/protection_settings_entity.dart';
import 'package:wird_app/core/services/app_permissions_registry.dart';
import 'package:wird_app/features/protection/domain/entities/blocked_app_entity.dart';

void main() {
  group('Protection Settings Tests', () {
    test('Default ProtectionSettingsEntity has protection enabled', () {
      const settings = ProtectionSettingsEntity();
      expect(settings.isWebProtectionEnabled, isFalse);
      expect(settings.isAppProtectionEnabled, isTrue);
      expect(settings.isKeywordFilteringEnabled, isTrue);
      expect(settings.blockDurationMinutes, 0); // Permanent/continuous
      expect(settings.preferredDnsProvider, 'cloudflare_family');
    });

    test('ProtectionSettingsModel JSON roundtrip preserves all values', () {
      const model = ProtectionSettingsModel(
        isWebProtectionEnabled: true,
        isAppProtectionEnabled: false,
        isKeywordFilteringEnabled: true,
        blockDurationMinutes: 120,
        blockMode: 'block_launch',
        spiritualReminderActive: true,
        voiceVerificationEnabled: true,
        preferredDnsProvider: 'cleanbrowsing_family',
        blockSocialDuringWird: true,
        socialReminderIntervalMinutes: 20,
      );

      final json = model.toJson();
      final fromJson = ProtectionSettingsModel.fromJson(json);

      expect(fromJson.isWebProtectionEnabled, isTrue);
      expect(fromJson.isAppProtectionEnabled, isFalse);
      expect(fromJson.blockDurationMinutes, 120);
      expect(fromJson.preferredDnsProvider, 'cleanbrowsing_family');
      expect(fromJson.blockSocialDuringWird, isTrue);
      expect(fromJson.socialReminderIntervalMinutes, 20);
    });
  });

  group('Blocked App Entity & Model Tests', () {
    test('BlockedAppEntity correctly identifies temporary block expiration', () {
      final now = DateTime.now();
      final activeBlockedUntil = now.add(const Duration(minutes: 60));
      final expiredBlockedUntil = now.subtract(const Duration(minutes: 5));

      final activeApp = BlockedAppEntity(
        packageName: 'com.instagram.android',
        appName: 'Instagram',
        isBlocked: true,
        blockedUntil: activeBlockedUntil,
      );

      final expiredApp = BlockedAppEntity(
        packageName: 'com.twitter.android',
        appName: 'X (Twitter)',
        isBlocked: true,
        blockedUntil: expiredBlockedUntil,
      );

      expect(activeApp.isTemporarilyBlocked, isTrue);
      expect(expiredApp.isTemporarilyBlocked, isFalse);
    });

    test('BlockedAppModel JSON roundtrip preserves block parameters', () {
      const model = BlockedAppModel(
        packageName: 'com.reddit.frontpage',
        appName: 'Reddit',
        isBlocked: true,
        blockInternetOnly: true,
        blockLaunch: false,
        category: 'social',
      );

      final json = model.toJson();
      final fromJson = BlockedAppModel.fromJson(json);

      expect(fromJson.packageName, 'com.reddit.frontpage');
      expect(fromJson.appName, 'Reddit');
      expect(fromJson.isBlocked, isTrue);
      expect(fromJson.blockInternetOnly, isTrue);
      expect(fromJson.blockLaunch, isFalse);
      expect(fromJson.category, 'social');
    });
  });

  group('Protection Stats Tests', () {
    test('ProtectionStatsModel parses daily blocks and victory maps correctly', () {
      final json = {
        'totalWebBlocks': 14,
        'totalAppBlocks': 8,
        'completedReminders': 6,
        'streakDays': 5,
        'lastActiveDate': '2026-11-21',
        'dailyWebBlocks': {'2026-11-21': 4, '2026-11-20': 10},
        'dailyAppBlocks': {'2026-11-21': 2},
        'dailyVictories': {'2026-11-21': 3},
      };

      final stats = ProtectionStatsModel.fromJson(json);
      expect(stats.totalWebBlocks, 14);
      expect(stats.totalAppBlocks, 8);
      expect(stats.completedReminders, 6);
      expect(stats.streakDays, 5);
      expect(stats.dailyWebBlocks['2026-11-21'], 4);
      expect(stats.dailyVictories['2026-11-21'], 3);
    });
  });

  group('Permissions Registry Tests', () {
    test('AppPermissionsRegistry contains all critical and optional permissions', () {
      final permissions = AppPermissionsRegistry.allPermissions;
      expect(permissions.isNotEmpty, isTrue);

      final ids = permissions.map((p) => p.id).toSet();
      expect(ids.contains('location'), isTrue);
      expect(ids.contains('notifications'), isTrue);
      expect(ids.contains('vpn'), isTrue);
      expect(ids.contains('accessibility'), isTrue);
      expect(ids.contains('usage_stats'), isTrue);
      expect(ids.contains('overlay'), isTrue);
      expect(ids.contains('battery'), isTrue);
      expect(ids.contains('microphone'), isTrue);

      final critical = permissions.where((p) => p.isCritical).toList();
      expect(critical.length, greaterThanOrEqualTo(4));
    });
  });
}
