import 'package:flutter/material.dart';

class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('ar'));
  }

  static const _localizedValues = <String, Map<String, String>>{
    'ar': {
      'app_name': 'وِرد',
      'app_subtitle': 'رفيقك اليومي للقرآن والأوراد والبركة',
      'home': 'الرئيسية',
      'mushaf': 'المصحف',
      'khatmahs': 'الختمات',
      'profile': 'حسابي',
      'settings': 'الإعدادات',
      'greeting': 'حيّاك الله',
      'inspiration': '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾',
      'hadith_sub': 'أحب الأعمال إلى الله أدومها وإن قل ✨',
      'today_target': 'ورد اليوم المستهدف',
      'read_in_app': 'اقرأ في التطبيق',
      'my_mushaf': 'مصحفي',
      'daily_wirds': 'أورادي اليومية',
      'add_wird': 'إضافة ورد',
      'no_wirds': 'لا توجد أوراد مسجلة بعد، اضغط على إضافة ورد للبدء!',
      'khatmah_title': 'الختمة القرآنية المباركة',
      'current_page': 'الصفحة الحالية',
      'remaining': 'المتبقي',
      'daily_target': 'الورد اليومي',
      'pages': 'صفحات',
      'from_page': 'من صفحة',
      'to_page': 'إلى صفحة',
      'surah_index': 'فهرس السور',
      'tafsir': 'التفسير الميسر',
      'done_reading': 'تم القراءة',
      'confirm_progress': 'تسجيل إتمام القراءة',
      'login': 'تسجيل الدخول',
      'register': 'إنشاء حساب جديد',
      'google_login': 'الدخول بواسطة حساب Google',
      'guest_mode': 'تخطي والمتابعة كزائر بدون حساب',
      'email': 'البريد الإلكتروني',
      'password': 'كلمة المرور',
      'name': 'الاسم الكريم',
      'logout': 'تسجيل الخروج',
      'language': 'لغة التطبيق (Language)',
      'arabic': 'العربية (Arabic)',
      'english': 'الإنجليزية (English)',
      'appearance': 'مظهر التطبيق',
      'system_theme': 'وضع الهاتف الافتراضي',
      'light_theme': 'الوضع الفاتح',
      'dark_theme': 'الوضع الداكن',
      'notifications': 'الإشعارات والتنبيهات',
      'enable_notifications': 'تفعيل الإشعارات والتذكيرات',
      'sound_effects': 'الأصوات والاهتزازات',
      'focus_mode': 'وضع التركيز وقفل السوشيال ميديا',
      'focus_mode_desc': 'تنبيه وقفل تطبيقات التشتيت وقت الورد',
      'pre_alarm': 'المنبه التحضيري',
      'minutes': 'دقائق',
      'cloud_sync': 'المزامنة السحابية والنسخ الاحتياطي',
      'sync_now': 'مزامنة الآن',
      'last_sync': 'آخر مزامنة: منذ لحظات',
      'edit_profile': 'تعديل البيانات الشخصية',
      'save_changes': 'حفظ التغييرات',
      'cancel': 'إلغاء',
      'delete_account': 'حذف الحساب نهائياً',
      'delete_confirm': 'هل أنت متأكد من حذف حسابك وكافة البيانات المرتبطة به؟ هذا الإجراء لا يمكن التراجع عنه.',
      'app_version': 'إصدار التطبيق',
      'share_app': 'مشاركة التطبيق مع الأصدقاء',
      'privacy_policy': 'سياسة الخصوصية وشروط الاستخدام',
      'streak': 'أيام التزام متتالية',
    },
    'en': {
      'app_name': 'Wird',
      'app_subtitle': 'Your Daily Companion for Quran & Spiritual Habits',
      'home': 'Home',
      'mushaf': 'Quran',
      'khatmahs': 'Khatmah',
      'profile': 'Profile',
      'settings': 'Settings',
      'greeting': 'Welcome',
      'inspiration': 'Verily, in the remembrance of Allah do hearts find rest.',
      'hadith_sub': 'The most beloved deeds to Allah are the most regular, even if small.',
      'today_target': "Today's Target Wird",
      'read_in_app': 'Read in App',
      'my_mushaf': 'Physical Mushaf',
      'daily_wirds': 'My Daily Wirds',
      'add_wird': 'Add Wird',
      'no_wirds': 'No wirds yet. Tap Add Wird to begin!',
      'khatmah_title': 'Quran Khatmah Plan',
      'current_page': 'Current Page',
      'remaining': 'Remaining',
      'daily_target': 'Daily Target',
      'pages': 'pages',
      'from_page': 'From Page',
      'to_page': 'To Page',
      'surah_index': 'Surah Index',
      'tafsir': 'Tafsir (Explanation)',
      'done_reading': 'Done Reading',
      'confirm_progress': 'Record Completion',
      'login': 'Sign In',
      'register': 'Create New Account',
      'google_login': 'Sign in with Google',
      'guest_mode': 'Continue as Guest',
      'email': 'Email Address',
      'password': 'Password',
      'name': 'Full Name',
      'logout': 'Sign Out',
      'language': 'App Language',
      'arabic': 'العربية (Arabic)',
      'english': 'English',
      'appearance': 'Appearance',
      'system_theme': 'System (Device Default)',
      'light_theme': 'Light Mode',
      'dark_theme': 'Dark Mode',
      'notifications': 'Notifications & Reminders',
      'enable_notifications': 'Enable Daily Reminders',
      'sound_effects': 'Sounds & Vibration',
      'focus_mode': 'Focus Mode & Social Blocker',
      'focus_mode_desc': 'Block distracting apps during Wird time',
      'pre_alarm': 'Pre-Wird Warm-up Alarm',
      'minutes': 'minutes',
      'cloud_sync': 'Cloud Sync & Backup',
      'sync_now': 'Sync Now',
      'last_sync': 'Last Synced: Just now',
      'edit_profile': 'Edit Profile',
      'save_changes': 'Save Changes',
      'cancel': 'Cancel',
      'delete_account': 'Delete Account Permanently',
      'delete_confirm': 'Are you sure you want to permanently delete your account and all associated data? This action cannot be undone.',
      'app_version': 'App Version',
      'share_app': 'Share App with Friends',
      'privacy_policy': 'Privacy Policy & Terms',
      'streak': 'Consecutive Streak Days',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['ar']?[key] ??
        key;
  }
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['ar', 'en'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
