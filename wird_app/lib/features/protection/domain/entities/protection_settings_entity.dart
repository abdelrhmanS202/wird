import 'package:equatable/equatable.dart';
import 'temptation_app_entity.dart';

class ProtectionSettingsEntity extends Equatable {
  final bool isWebProtectionEnabled;
  final bool isAppProtectionEnabled;
  final bool isKeywordFilteringEnabled;
  final int blockDurationMinutes; // 0 = continuous/permanent
  final String blockMode; // 'block_launch', 'block_internet', 'both'
  final bool spiritualReminderActive;
  final bool voiceVerificationEnabled;
  final String preferredDnsProvider; // 'cloudflare_family', 'cleanbrowsing_family', 'adguard_family'
  final bool blockSocialDuringPrayer; // Block social media completely during prayer times
  final int prayerBlockDurationMinutes; // Duration of block after azan (default 30 mins)
  final bool blockSocialDuringWird; // Block social media completely during wird time
  final int socialReminderIntervalMinutes; // Cooldown outside wird/prayer time: 1 to 40 minutes
  final List<TemptationAppEntity> temptationApps; // Apps marked as adult/temptation triggers (blocked in app & browser)
  final List<String> customWebsites; // Custom blocked websites / links
  final List<String> customKeywords; // Custom indirect / adult search keywords

  const ProtectionSettingsEntity({
    this.isWebProtectionEnabled = false,
    this.isAppProtectionEnabled = true,
    this.isKeywordFilteringEnabled = true,
    this.blockDurationMinutes = 0,
    this.blockMode = 'block_launch',
    this.spiritualReminderActive = true,
    this.voiceVerificationEnabled = true,
    this.preferredDnsProvider = 'cloudflare_family',
    this.blockSocialDuringPrayer = true,
    this.prayerBlockDurationMinutes = 30,
    this.blockSocialDuringWird = true,
    this.socialReminderIntervalMinutes = 15,
    this.temptationApps = const [],
    this.customWebsites = const [],
    this.customKeywords = const [],
  });

  ProtectionSettingsEntity copyWith({
    bool? isWebProtectionEnabled,
    bool? isAppProtectionEnabled,
    bool? isKeywordFilteringEnabled,
    int? blockDurationMinutes,
    String? blockMode,
    bool? spiritualReminderActive,
    bool? voiceVerificationEnabled,
    String? preferredDnsProvider,
    bool? blockSocialDuringPrayer,
    int? prayerBlockDurationMinutes,
    bool? blockSocialDuringWird,
    int? socialReminderIntervalMinutes,
    List<TemptationAppEntity>? temptationApps,
    List<String>? customWebsites,
    List<String>? customKeywords,
  }) {
    return ProtectionSettingsEntity(
      isWebProtectionEnabled: isWebProtectionEnabled ?? this.isWebProtectionEnabled,
      isAppProtectionEnabled: isAppProtectionEnabled ?? this.isAppProtectionEnabled,
      isKeywordFilteringEnabled: isKeywordFilteringEnabled ?? this.isKeywordFilteringEnabled,
      blockDurationMinutes: blockDurationMinutes ?? this.blockDurationMinutes,
      blockMode: blockMode ?? this.blockMode,
      spiritualReminderActive: spiritualReminderActive ?? this.spiritualReminderActive,
      voiceVerificationEnabled: voiceVerificationEnabled ?? this.voiceVerificationEnabled,
      preferredDnsProvider: preferredDnsProvider ?? this.preferredDnsProvider,
      blockSocialDuringPrayer: blockSocialDuringPrayer ?? this.blockSocialDuringPrayer,
      prayerBlockDurationMinutes: prayerBlockDurationMinutes ?? this.prayerBlockDurationMinutes,
      blockSocialDuringWird: blockSocialDuringWird ?? this.blockSocialDuringWird,
      socialReminderIntervalMinutes: socialReminderIntervalMinutes ?? this.socialReminderIntervalMinutes,
      temptationApps: temptationApps ?? this.temptationApps,
      customWebsites: customWebsites ?? this.customWebsites,
      customKeywords: customKeywords ?? this.customKeywords,
    );
  }

  @override
  List<Object?> get props => [
        isWebProtectionEnabled,
        isAppProtectionEnabled,
        isKeywordFilteringEnabled,
        blockDurationMinutes,
        blockMode,
        spiritualReminderActive,
        voiceVerificationEnabled,
        preferredDnsProvider,
        blockSocialDuringPrayer,
        prayerBlockDurationMinutes,
        blockSocialDuringWird,
        socialReminderIntervalMinutes,
        temptationApps,
        customWebsites,
        customKeywords,
      ];
}
