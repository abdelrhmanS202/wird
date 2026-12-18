enum SoundCategory {
  sleep,       // ورد النوم والسكينة
  prayer,      // موعد الصلاة والأذان
  quran,       // الورد القرآني
  friday,      // يوم الجمعة والصلاة على النبي
  dhikr,       // أذكار واستغفار وتسبيح
  temptation,  // حظر الفتن والمحتوى المحظور
  tones,       // رنات هادئة وقصيرة
}

class SoundEntry {
  final String id;
  final String title;
  final String subtitle;
  final String sheikhName;
  final SoundCategory category;
  final String rawName;
  final String assetPath;
  final String durationText;
  final bool isCustom;

  const SoundEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.sheikhName,
    required this.category,
    required this.rawName,
    required this.assetPath,
    required this.durationText,
    this.isCustom = false,
  });

  String get categoryArabicLabel {
    switch (category) {
      case SoundCategory.sleep:
        return 'ورد النوم والسكينة 🌙';
      case SoundCategory.prayer:
        return 'موعد الصلاة 🕌';
      case SoundCategory.quran:
        return 'الورد القرآني 📖';
      case SoundCategory.friday:
        return 'نفحات الجمعة المباركة 🌸';
      case SoundCategory.dhikr:
        return 'أذكار وتسبيح 🕊️';
      case SoundCategory.temptation:
        return 'حماية من الفتن 🛡️';
      case SoundCategory.tones:
        return 'نغمات هادئة قصيرة 🔔';
    }
  }
}

/// سجل الأصوات المعتمد للتطبيق (Sound Catalog / Registry)
/// يتيح إضافة أي ملف صوتي جديد بسهولة وتصنيفه بحسب الشيخ ونوع الورد أو التنبيه.
class SoundCatalog {
  static const List<SoundEntry> builtInSounds = [
    // 1. أذكار الجمعة والصلاة على النبي ﷺ
    SoundEntry(
      id: 'yaaimsale',
      title: 'صلِّ على محمد ﷺ 🌸',
      subtitle: 'تذكير بالصلاة على النبي محمد ﷺ',
      sheikhName: 'صوت مخصص',
      category: SoundCategory.friday,
      rawName: 'sle_ai_mohmed',
      assetPath: 'audio/sleAiMohmed.m4a',
      durationText: '5 ثوانٍ',
      isCustom: true,
    ),
    SoundEntry(
      id: 'dosari_salawat',
      title: '﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾ 🌸',
      subtitle: 'الصلاة والتسليم على الحبيب المصطفى ﷺ',
      sheikhName: 'الشيخ ياسر الدوسري',
      category: SoundCategory.friday,
      rawName: 'quran_salawat_dosari',
      assetPath: 'audio/quran_salawat_dosari.mp3',
      durationText: '17 ثانية',
    ),
    SoundEntry(
      id: 'minshawi_salawat',
      title: '﴿ إِنَّ اللَّهَ وَمَلَائِكَتَهُ يُصَلُّونَ عَلَى النَّبِيِّ ﴾ 🌸',
      subtitle: 'الصلاة والتسليم على الحبيب المصطفى ﷺ',
      sheikhName: 'الشيخ محمد صديق المنشاوي',
      category: SoundCategory.friday,
      rawName: 'quran_salawat_minshawi',
      assetPath: 'audio/quran_salawat_minshawi.mp3',
      durationText: '18 ثانية',
    ),

    // 2. ورد النوم وسَكَن الليل
    SoundEntry(
      id: 'alafasy_subata',
      title: '﴿ وَجَعَلْنَا نَوْمَكُمْ سُبَاتًا ﴾ 🌙',
      subtitle: 'تلاوة هادئة لراحة البدن وسكون الليل',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.sleep,
      rawName: 'quran_subata',
      assetPath: 'audio/quran_subata.mp3',
      durationText: '3 ثوانٍ',
    ),

    // 3. الورد القرآني
    SoundEntry(
      id: 'alafasy_tatmain',
      title: '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾ 🤍',
      subtitle: 'سكينة القلب وطمأنينة النفس مع القرآن',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.quran,
      rawName: 'quran_tatmain',
      assetPath: 'audio/quran_tatmain.mp3',
      durationText: '5 ثوانٍ',
    ),
    SoundEntry(
      id: 'alafasy_bismillah',
      title: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ 🌿',
      subtitle: 'افتتاح خاشع مبارك للورد اليومي',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.quran,
      rawName: 'quran_bismillah',
      assetPath: 'audio/quran_bismillah.mp3',
      durationText: '3 ثوانٍ',
    ),
    SoundEntry(
      id: 'alafasy_fatihah',
      title: 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ 🤍',
      subtitle: 'فاتحة الكتاب المباركة - مشاري العفاسي',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.quran,
      rawName: 'quran_alhamdulillah',
      assetPath: 'audio/quran_alhamdulillah.mp3',
      durationText: '3 ثوانٍ',
    ),
    SoundEntry(
      id: 'alafasy_ikhlas',
      title: 'قُلْ هُوَ اللَّهُ أَحَدٌ ✨',
      subtitle: 'سورة الإخلاص وتوحيد الله',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.quran,
      rawName: 'quran_ikhlas',
      assetPath: 'audio/quran_ikhlas.mp3',
      durationText: '2.5 ثانية',
    ),
    SoundEntry(
      id: 'alafasy_inshirah',
      title: 'أَلَمْ نَشْرَحْ لَكَ صَدْرَكَ 🕊️',
      subtitle: 'سورة الشرح وبشارة التيسير',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.quran,
      rawName: 'quran_inshirah',
      assetPath: 'audio/quran_inshirah.mp3',
      durationText: '3 ثوانٍ',
    ),

    // 4. مواعيد الصلاة
    SoundEntry(
      id: 'makkah_adhan_short',
      title: 'أذان الحرم المكي الشريف 🕌',
      subtitle: 'الله أكبر الله أكبر - نداء الصلاة',
      sheikhName: 'مؤذنو الحرم المكي',
      category: SoundCategory.prayer,
      rawName: 'quran_bismillah',
      assetPath: 'audio/quran_bismillah.mp3',
      durationText: '3 ثوانٍ',
    ),

    // 5. حماية من الفتن والمحتوى المحظور
    SoundEntry(
      id: 'dossari_warning',
      title: 'استعاذة وتحذير رباني خاشع 🛡️',
      subtitle: 'تلاوة رادعة بصوت الشيخ مشاري العفاسي',
      sheikhName: 'الشيخ مشاري العفاسي',
      category: SoundCategory.temptation,
      rawName: 'quran_tatmain',
      assetPath: 'audio/quran_tatmain.mp3',
      durationText: '5 ثوانٍ',
    ),

    // 6. نغمات هادئة قصيرة
    SoundEntry(
      id: 'tone_gentle',
      title: 'رنة هادئة ناعمة 🔔',
      subtitle: 'جرس متناغم هادئ وسريع',
      sheikhName: 'نغمة هادئة',
      category: SoundCategory.tones,
      rawName: 'tone_gentle',
      assetPath: 'audio/tone_gentle.wav',
      durationText: 'ثانيتان',
    ),
    SoundEntry(
      id: 'tone_serene',
      title: 'نغمة الصفاء والسكينة 🌸',
      subtitle: 'رنة روحية عميقة مريحة للأعصاب',
      sheikhName: 'نغمة روحية',
      category: SoundCategory.tones,
      rawName: 'tone_serene',
      assetPath: 'audio/tone_serene.wav',
      durationText: '1.8 ثانية',
    ),
    SoundEntry(
      id: 'tone_ping',
      title: 'نقرة تنبيه خفيفة ⚡',
      subtitle: 'تنبيه سريع جداً وبسيط',
      sheikhName: 'نغمة سريعة',
      category: SoundCategory.tones,
      rawName: 'tone_ping',
      assetPath: 'audio/tone_ping.wav',
      durationText: 'ثانية واحدة',
    ),
  ];

  /// جلب كافة الأصوات المتاحة لسياق محدد
  static List<SoundEntry> getByCategory(SoundCategory category) {
    return builtInSounds.where((s) => s.category == category).toList();
  }

  /// البحث عن صوت بالمعرف الخاص به
  static SoundEntry? findById(String id) {
    try {
      return builtInSounds.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  /// البحث عن صوت باسم الملف الخام (res/raw)
  static SoundEntry? findByRawName(String rawName) {
    try {
      return builtInSounds.firstWhere((s) => s.rawName == rawName);
    } catch (_) {
      return null;
    }
  }

  /// ترشيح الصوت الافتراضي ليوم الجمعة
  static SoundEntry getFridayDefaultSound() {
    return builtInSounds.firstWhere((s) => s.id == 'dosari_salawat');
  }

  /// ترشيح الصوت الافتراضي لورد النوم
  static SoundEntry getSleepDefaultSound() {
    return builtInSounds.firstWhere((s) => s.id == 'alafasy_subata');
  }

  /// ترشيح الصوت الافتراضي لورد القرآن
  static SoundEntry getQuranDefaultSound() {
    return builtInSounds.firstWhere((s) => s.id == 'alafasy_tatmain');
  }
}
