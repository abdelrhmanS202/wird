class ApiEndpoints {
  /// Public Web Base URL (Privacy Policy, Terms, Account Deletion)
  static const String webBaseUrl = 'https://wird.ordrna.com';
  static const String privacyPolicyUrl = '$webBaseUrl/privacy';
  static const String termsOfUseUrl = '$webBaseUrl/terms';
  static const String deleteAccountWebUrl = '$webBaseUrl/delete-account';
  static const String supportEmail = 'support@ordrna.com';

  /// Production Base URL for https://wird.ordrna.com
  static const String productionBaseUrl = '$webBaseUrl/api/v1';

  /// Resolves the API Base URL: defaults to production https://wird.ordrna.com/api/v1
  static String get defaultBaseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) return envUrl;
    return productionBaseUrl;
  }

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String googleLogin = '/auth/google';
  static const String profile = '/auth/me';
  static const String authProfile = '/auth/profile';
  static const String authSettings = '/auth/settings';
  static const String refreshToken = '/auth/refresh-token';
  static const String deleteAccount = '/auth/account';
  static const String logout = '/auth/logout';

  // Spiritual Audit
  static const String auditToday = '/audit/today';
  static const String auditToggle = '/audit/toggle';

  // Custom Audio Library
  static const String customAudios = '/custom-audios';

  // Khatmah
  static const String khatmahs = '/khatmahs';
  static const String currentKhatmah = '/khatmahs/current';
  static const String logKhatmahProgress = '/khatmahs/progress';

  // Wirds
  static const String wirds = '/wirds';

  // Prayer & Adhan Settings
  static const String prayerSettings = '/prayer/settings';
  static const String prayerCustomAudio = '/prayer/custom-audio';

  // Sync
  static const String offlineSync = '/sync';

  // Tasbih & Analytics Dashboard
  static const String tasbihToday = '/tasbih/today';
  static const String tasbihSync = '/tasbih/sync';
  static const String analyticsDashboard = '/analytics/dashboard';

  // Protection Events
  static const String protectionEvents = '/protection/events';

  // Quran Online Recitation Transcription Proxy
  static const String quranTranscribe = '/quran/transcribe';
}
