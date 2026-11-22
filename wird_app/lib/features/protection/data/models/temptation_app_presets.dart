import '../models/temptation_app_model.dart';

class TemptationAppPresets {
  static const List<TemptationAppModel> defaults = [
    TemptationAppModel(
      packageName: 'com.twitter.android',
      appName: 'X (Twitter)',
      associatedDomains: ['twitter.com', 'x.com', 't.co', 'mobile.twitter.com'],
      associatedKeywords: ['twitter', 'تويتر', 'x.com', 'منصة إكس', 'تغريدات'],
      isBlocked: true,
    ),
    TemptationAppModel(
      packageName: 'com.reddit.frontpage',
      appName: 'Reddit',
      associatedDomains: ['reddit.com', 'redd.it', 'old.reddit.com'],
      associatedKeywords: ['reddit', 'ريديت', 'ريدت'],
      isBlocked: true,
    ),
    TemptationAppModel(
      packageName: 'com.zhiliaoapp.musically',
      appName: 'TikTok',
      associatedDomains: ['tiktok.com', 'vt.tiktok.com'],
      associatedKeywords: ['tiktok', 'تيك توك', 'تيكتوك'],
      isBlocked: true,
    ),
    TemptationAppModel(
      packageName: 'com.instagram.android',
      appName: 'Instagram',
      associatedDomains: ['instagram.com'],
      associatedKeywords: ['instagram', 'انستغرام', 'انستقرام', 'إنستغرام'],
      isBlocked: true,
    ),
    TemptationAppModel(
      packageName: 'com.instagram.barcelona',
      appName: 'Threads',
      associatedDomains: ['threads.net'],
      associatedKeywords: ['threads', 'ثريدز'],
      isBlocked: true,
    ),
    TemptationAppModel(
      packageName: 'com.tumblr',
      appName: 'Tumblr',
      associatedDomains: ['tumblr.com'],
      associatedKeywords: ['tumblr', 'تمبلر'],
      isBlocked: true,
    ),
    TemptationAppModel(
      packageName: 'org.telegram.messenger',
      appName: 'Telegram',
      associatedDomains: ['t.me', 'telegram.org'],
      associatedKeywords: ['telegram', 'تيليجرام', 'تليجرام'],
      isBlocked: false,
    ),
    TemptationAppModel(
      packageName: 'com.pinterest',
      appName: 'Pinterest',
      associatedDomains: ['pinterest.com', 'pin.it'],
      associatedKeywords: ['pinterest', 'بينترست'],
      isBlocked: false,
    ),
  ];

  /// Finds suggested preset domains and keywords for a given package name, app name, link, or keyword
  static TemptationAppModel? findPreset(String query, [String? secondQuery]) {
    final q1 = query.trim().toLowerCase();
    final q2 = (secondQuery ?? '').trim().toLowerCase();
    final combined = '$q1 $q2'.trim();

    for (final preset in defaults) {
      final pPkg = preset.packageName.toLowerCase();
      final pName = preset.appName.toLowerCase();

      if (pPkg == q1 || pPkg == q2 || combined.contains(pPkg)) return preset;
      if (pName == q1 || pName == q2 || combined.contains(pName) || (q1.length >= 2 && pName.contains(q1))) return preset;

      // Check domains (e.g. twitter.com, x.com, reddit.com, etc.)
      for (final domain in preset.associatedDomains) {
        final dLower = domain.toLowerCase();
        if (q1.contains(dLower) || dLower.contains(q1) || q2.contains(dLower)) return preset;
      }

      // Check keywords (e.g. تويتر, x, twitter, ريديت, etc.)
      for (final kw in preset.associatedKeywords) {
        final kLower = kw.toLowerCase();
        if (q1 == kLower || q2 == kLower || combined.contains(kLower)) return preset;
      }
    }
    return null;
  }
}
