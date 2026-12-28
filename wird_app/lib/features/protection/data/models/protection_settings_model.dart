import '../../domain/entities/protection_settings_entity.dart';
import 'temptation_app_model.dart';

class ProtectionSettingsModel extends ProtectionSettingsEntity {
  const ProtectionSettingsModel({
    super.isWebProtectionEnabled,
    super.isAppProtectionEnabled,
    super.isKeywordFilteringEnabled,
    super.blockDurationMinutes,
    super.blockMode,
    super.spiritualReminderActive,
    super.voiceVerificationEnabled,
    super.preferredDnsProvider,
    super.blockSocialDuringPrayer,
    super.prayerBlockDurationMinutes,
    super.blockSocialDuringWird,
    super.socialReminderIntervalMinutes,
    super.temptationApps,
    super.customWebsites,
    super.customKeywords,
  });

  factory ProtectionSettingsModel.fromJson(Map<String, dynamic> json) {
    List<TemptationAppModel> apps = [];
    final rawApps = json['temptationApps'] ?? json['temptation_apps'];
    if (rawApps is List) {
      for (final item in rawApps) {
        if (item is Map) {
          apps.add(TemptationAppModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    List<String> websites = [];
    final rawWebsites = json['customWebsites'] ?? json['custom_websites'];
    if (rawWebsites is List) {
      websites = rawWebsites.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }

    List<String> keywords = [];
    final rawKeywords = json['customKeywords'] ?? json['custom_keywords'];
    if (rawKeywords is List) {
      keywords = rawKeywords.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    }

    return ProtectionSettingsModel(
      isWebProtectionEnabled: json['is_web_protection_enabled'] as bool? ?? json['isWebProtectionEnabled'] as bool? ?? true,
      isAppProtectionEnabled: json['is_app_protection_enabled'] as bool? ?? json['isAppProtectionEnabled'] as bool? ?? true,
      isKeywordFilteringEnabled: json['is_keyword_filtering_enabled'] as bool? ?? json['isKeywordFilteringEnabled'] as bool? ?? true,
      blockDurationMinutes: (json['block_duration_minutes'] as num?)?.toInt() ?? (json['blockDurationMinutes'] as num?)?.toInt() ?? 0,
      blockMode: json['block_mode'] as String? ?? json['blockMode'] as String? ?? 'block_launch',
      spiritualReminderActive: json['spiritual_reminder_active'] as bool? ?? json['spiritualReminderActive'] as bool? ?? true,
      voiceVerificationEnabled: json['voice_verification_enabled'] as bool? ?? json['voiceVerificationEnabled'] as bool? ?? true,
      preferredDnsProvider: json['preferred_dns_provider'] as String? ?? json['preferredDnsProvider'] as String? ?? 'cloudflare_family',
      blockSocialDuringPrayer: json['block_social_during_prayer'] as bool? ?? json['blockSocialDuringPrayer'] as bool? ?? true,
      prayerBlockDurationMinutes: (json['prayer_block_duration_minutes'] as num?)?.toInt() ?? (json['prayerBlockDurationMinutes'] as num?)?.toInt() ?? 30,
      blockSocialDuringWird: json['block_social_during_wird'] as bool? ?? json['blockSocialDuringWird'] as bool? ?? true,
      socialReminderIntervalMinutes: ((json['social_reminder_interval_minutes'] ?? json['socialReminderIntervalMinutes']) as num? ?? 15).toInt().clamp(1, 40),
      temptationApps: apps,
      customWebsites: websites,
      customKeywords: keywords,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'is_web_protection_enabled': isWebProtectionEnabled,
      'is_app_protection_enabled': isAppProtectionEnabled,
      'is_keyword_filtering_enabled': isKeywordFilteringEnabled,
      'block_duration_minutes': blockDurationMinutes,
      'block_mode': blockMode,
      'spiritual_reminder_active': spiritualReminderActive,
      'voice_verification_enabled': voiceVerificationEnabled,
      'preferred_dns_provider': preferredDnsProvider,
      'block_social_during_prayer': blockSocialDuringPrayer,
      'prayer_block_duration_minutes': prayerBlockDurationMinutes,
      'block_social_during_wird': blockSocialDuringWird,
      'social_reminder_interval_minutes': socialReminderIntervalMinutes,
      'temptation_apps': temptationApps.map((e) => TemptationAppModel.fromEntity(e).toJson()).toList(),
      'custom_websites': customWebsites,
      'custom_keywords': customKeywords,
    };
  }

  factory ProtectionSettingsModel.fromEntity(ProtectionSettingsEntity entity) {
    return ProtectionSettingsModel(
      isWebProtectionEnabled: entity.isWebProtectionEnabled,
      isAppProtectionEnabled: entity.isAppProtectionEnabled,
      isKeywordFilteringEnabled: entity.isKeywordFilteringEnabled,
      blockDurationMinutes: entity.blockDurationMinutes,
      blockMode: entity.blockMode,
      spiritualReminderActive: entity.spiritualReminderActive,
      voiceVerificationEnabled: entity.voiceVerificationEnabled,
      preferredDnsProvider: entity.preferredDnsProvider,
      blockSocialDuringPrayer: entity.blockSocialDuringPrayer,
      prayerBlockDurationMinutes: entity.prayerBlockDurationMinutes,
      blockSocialDuringWird: entity.blockSocialDuringWird,
      socialReminderIntervalMinutes: entity.socialReminderIntervalMinutes,
      temptationApps: entity.temptationApps,
      customWebsites: entity.customWebsites,
      customKeywords: entity.customKeywords,
    );
  }
}
