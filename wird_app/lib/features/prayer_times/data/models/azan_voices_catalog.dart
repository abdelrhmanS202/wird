class AzanVoiceItem {
  final String id;
  final String name;
  final String reciter;
  final String location;
  final String category; // 'haramain', 'egypt', 'world', 'offline'
  final String? audioUrl;
  final String? fajrAudioUrl;
  final String rawName;
  final String assetPath;

  const AzanVoiceItem({
    required this.id,
    required this.name,
    required this.reciter,
    required this.location,
    required this.category,
    required this.audioUrl,
    this.fajrAudioUrl,
    this.rawName = 'azan',
    this.assetPath = 'audio/azan.mp3',
  });

  bool get hasDedicatedFajr => fajrAudioUrl != null && fajrAudioUrl!.isNotEmpty;
}

class PrePrayerSoundItem {
  final String id;
  final String name;
  final String description;
  final String? audioUrl;
  final String rawName;
  final String? assetPath;
  final bool isFajrOnly;
  final bool supportsFajr;

  const PrePrayerSoundItem({
    required this.id,
    required this.name,
    required this.description,
    this.audioUrl,
    required this.rawName,
    this.assetPath,
    this.isFajrOnly = false,
    this.supportsFajr = false,
  });
}

class AzanVoicesCatalog {
  static const String _kiwifuBase = 'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/';

  static const List<AzanVoiceItem> voices = [
    // 1. عمالقة القراء والمؤذنين في مصر (في المقدمة مرتبين بالأشهر)
    AzanVoiceItem(
      id: 'naqshbandi',
      name: 'أذان الشيخ سيد النقشبندي',
      reciter: 'الشيخ سيد النقشبندي',
      location: 'مصر • الافتراضي (بدون إنترنت)',
      category: 'egypt',
      audioUrl: null,
      rawName: 'azan_naqshbandi',
      assetPath: 'audio/azan_naqshbandi.mp3',
    ),
    AzanVoiceItem(
      id: 'refaat',
      name: 'الأذان المصري التراثي الخالد',
      reciter: 'الشيخ محمد رفعت',
      location: 'القاهرة، مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Muhammad_Refaat_-_Cairo_(محمد_رفعت_-_القاهرة).mp3',
      fajrAudioUrl: '${_kiwifuBase}Adhan_Fajr_Cairo_Egypt_(أذان_الفجر_القاهرة_مصر).mp3',
    ),
    AzanVoiceItem(
      id: 'abdulbasit',
      name: 'أذان الشيخ عبد الباسط عبد الصمد',
      reciter: 'الشيخ عبد الباسط عبد الصمد',
      location: 'مصر / القدس',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Abdulbasit_Abdusamad_1_-_Egypt_(عبد_الباسط_عبد_الصمد_-_مصر).mp3',
      fajrAudioUrl: '${_kiwifuBase}Abdulbasit_Abdusamad_6_-_Fajr_Egypt_(عبد_الباسط_عبد_الصمد_-_فجر_مصر).mp3',
    ),
    AzanVoiceItem(
      id: 'minshawi',
      name: 'أذان الشيخ محمد صديق المنشاوي',
      reciter: 'الشيخ محمد صديق المنشاوي',
      location: 'مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Mohamed_Siddiq_El-Minshawi_-_Egypt_1_(محمد_صديق_المنشاوي_-_مصر).mp3',
    ),
    AzanVoiceItem(
      id: 'hussary',
      name: 'أذان الشيخ محمود خليل الحصري',
      reciter: 'الشيخ محمود خليل الحصري',
      location: 'القاهرة، مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Mahmoud_Khalil_Al_Hussary_-_Cairo_(محمود_خليل_الحصري_-_القاهرة).mp3',
    ),
    AzanVoiceItem(
      id: 'toubar',
      name: 'أذان الشيخ نصر الدين طوبار',
      reciter: 'الشيخ نصر الدين طوبار',
      location: 'مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Nasreddine_Toubar_(نصر_الدين_طوبار).mp3',
      fajrAudioUrl: '${_kiwifuBase}Fajr_Adhan_by_Nasreddine_Toubar_(اذان_الفجر_بصوت_نصر_الدين_طوبار).mp3',
    ),
    AzanVoiceItem(
      id: 'banna',
      name: 'أذان الشيخ محمود علي البنا',
      reciter: 'الشيخ محمود علي البنا',
      location: 'القاهرة، مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Mahmoud_Ali_Al_Banna_-_Cairo_(محمود_علي_البنا_-_القاهرة).mp3',
    ),
    AzanVoiceItem(
      id: 'mustafa_ismail',
      name: 'أذان الشيخ مصطفى إسماعيل',
      reciter: 'الشيخ مصطفى إسماعيل',
      location: 'مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Mustafa_Ismail_-_Egypt_(مصطفى_إسماعيل_-_مصر).mp3',
    ),
    AzanVoiceItem(
      id: 'shuaisha',
      name: 'أذان الشيخ أبو العينين شعيشع',
      reciter: 'الشيخ أبو العينين شعيشع',
      location: 'القاهرة، مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Abul_Ainain_Shuaisha_-_Cairo_(أبو_العينين_شعيشع_-_القاهرة).mp3',
    ),
    AzanVoiceItem(
      id: 'nuinaa',
      name: 'أذان الشيخ أحمد نعينع',
      reciter: 'الشيخ أحمد نعينع',
      location: 'القاهرة، مصر',
      category: 'egypt',
      audioUrl: '${_kiwifuBase}Ahmed_Nuinaa_2_-_Cairo_(أحمد_نعينع_-_القاهرة).mp3',
    ),

    // 2. أشهر مؤذني الحرمين الشريفين والخليج (مرتبين بالأشهر)
    AzanVoiceItem(
      id: 'makkah',
      name: 'أذان الحرم المكي الشريف',
      reciter: 'الشيخ علي بن أحمد ملا',
      location: 'مكة المكرمة',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Ali_Ibn_Ahmad_Mala_1_-_Al_Haram_Al_Maki_(علي_بن_أحمد_ملا_-_الحرم_المكي).mp3',
      fajrAudioUrl: '${_kiwifuBase}Adhan_Fajr_Al_Haram_Al_Maki_(أذان_الفجر_الحرم_المكي).mp3',
    ),
    AzanVoiceItem(
      id: 'madinah',
      name: 'أذان المسجد النبوي الشريف',
      reciter: 'الشيخ عبد المجيد السريحي',
      location: 'المدينة المنورة',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Adhan_Al_Haram_Al_Madani_-_Al_Madinah_1_(أذان_الحرم_المدني_-_المدينة_المنورة).mp3',
      fajrAudioUrl: '${_kiwifuBase}Adhan_Fajr_Al_Haram_Al_Madani_(أذان_الفجر_الحرم_المدني).mp3',
    ),
    AzanVoiceItem(
      id: 'alafasy',
      name: 'الأذان الكويتي العذب',
      reciter: 'الشيخ مشاري راشد العفاسي',
      location: 'الكويت',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Mishary_Rashid_Alafasy_1_-_Kuwait_(مشاري_راشد_العفاسي_-_الكويت).mp3',
      fajrAudioUrl: '${_kiwifuBase}Mishary_Rashid_Alafasy_3_-_Fajr_Kuwait_(مشاري_راشد_العفاسي_-_فجر_الكويت).mp3',
    ),
    AzanVoiceItem(
      id: 'dosari',
      name: 'أذان الشيخ ياسر الدوسري',
      reciter: 'الشيخ ياسر الدوسري',
      location: 'المملكة العربية السعودية',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Yasser_Al-Dosari_-_Saudi_Arabia_(ياسر_الدوسري_-_المملكة_العربية_السعودية).mp3',
    ),
    AzanVoiceItem(
      id: 'qatami',
      name: 'أذان الشيخ ناصر القطامي',
      reciter: 'الشيخ ناصر القطامي',
      location: 'الرياض، السعودية',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Nasser_Al_Qatami_-_HQ_(ناصر_القطامي).mp3',
    ),
    AzanVoiceItem(
      id: 'hadrawe',
      name: 'أذان الحرم المكي — حضراوي',
      reciter: 'الشيخ فاروق عبد الرحمن حضراوي',
      location: 'مكة المكرمة',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Faruq_Abdul_Rahman_Hadrawe_-_Al_Haram_Al_Maki_(فاروق_عبدالرحمن_حضراوي_-_الحرم_المكي).mp3',
    ),
    AzanVoiceItem(
      id: 'fedah',
      name: 'أذان الحرم المكي — نايف فداح',
      reciter: 'الشيخ نايف فداح',
      location: 'مكة المكرمة',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Nayf_Fedah_-_Al_Haram_Al_Maki_(نايف_فداح_-_الحرم_المكي).mp3',
    ),
    AzanVoiceItem(
      id: 'yamani',
      name: 'أذان الشيخ وديع اليمني',
      reciter: 'الشيخ وديع اليمني',
      location: 'اليمن / الخليج',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Wadi_Al_Yamani_(وديع_اليمني).mp3',
    ),
    AzanVoiceItem(
      id: 'nafees',
      name: 'أذان الشيخ أحمد النفيس',
      reciter: 'الشيخ أحمد النفيس',
      location: 'الكويت',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Ahmad_Al_Nafees_(أحمد_النفيس).mp3',
    ),
    AzanVoiceItem(
      id: 'junayd',
      name: 'أذان الشيخ طه الجنيد',
      reciter: 'الشيخ طه الجنيد',
      location: 'البحرين',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Taha_Al_Junayd_(طه_الجنيد).mp3',
    ),
    AzanVoiceItem(
      id: 'zahrani',
      name: 'أذان الشيخ منصور الزهراني',
      reciter: 'الشيخ منصور الزهراني',
      location: 'السعودية',
      category: 'haramain',
      audioUrl: '${_kiwifuBase}Mansur_Al_Zahrane_-_HQ_(منصور_الزهراني).mp3',
    ),

    // 3. المسجد الأقصى والعالم الإسلامي
    AzanVoiceItem(
      id: 'aqsa',
      name: 'أذان المسجد الأقصى المبارك',
      reciter: 'مؤذنو بيت المقدس',
      location: 'القدس، فلسطين',
      category: 'world',
      audioUrl: '${_kiwifuBase}Adhan_Al_Aqsa_-_Jerusalem_(أذان_المسجد_الأقصى_-_القدس).mp3',
    ),
    AzanVoiceItem(
      id: 'qazaz',
      name: 'أذان المسجد الأقصى — ناجي قزاز',
      reciter: 'الشيخ ناجي قزاز',
      location: 'القدس، فلسطين',
      category: 'world',
      audioUrl: '${_kiwifuBase}Najee_Qazaz_-_Al_Aqsa_Jerusalem_(ناجي_قزاز_-_المسجد_الأقصى_القدس).mp3',
    ),
    AzanVoiceItem(
      id: 'kazabri',
      name: 'أذان الشيخ عمر القزابري',
      reciter: 'الشيخ عمر القزابري',
      location: 'المغرب',
      category: 'world',
      audioUrl: '${_kiwifuBase}Omar_Al_Kazabri_(عمر_القزابري).mp3',
    ),
    AzanVoiceItem(
      id: 'dubai',
      name: 'أذان دبي العذب',
      reciter: 'مؤذنو دبي',
      location: 'الإمارات العربية المتحدة',
      category: 'world',
      audioUrl: '${_kiwifuBase}Adhan_Dubai_UAE_(أذان_دبي_الإمارات).mp3',
    ),
    AzanVoiceItem(
      id: 'syria',
      name: 'أذان بلاد الشام التراثي',
      reciter: 'مؤذنو دمشق',
      location: 'سوريا',
      category: 'world',
      audioUrl: '${_kiwifuBase}Adhan_Syria_(أذان_سوريا).mp3',
    ),
    AzanVoiceItem(
      id: 'turkey',
      name: 'الأذان التركي الهادئ',
      reciter: 'مقام تركي أصيل',
      location: 'تركيا',
      category: 'world',
      audioUrl: '${_kiwifuBase}Adhan_Turkey_1_(أذان_تركيا).mp3',
    ),

    // 4. مدمج بدون إنترنت
    AzanVoiceItem(
      id: 'local_azan',
      name: 'الأذان المدمج بالتطبيق (بدون إنترنت)',
      reciter: 'تسجيل مدمج موثوق',
      location: 'مدمج بالتطبيق',
      category: 'offline',
      audioUrl: null,
      rawName: 'azan',
      assetPath: 'audio/azan.mp3',
    ),
    AzanVoiceItem(
      id: 'azan_12',
      name: 'أذان مميز',
      reciter: 'تسجيل مدمج موثوق',
      location: 'مدمج بالتطبيق',
      category: 'offline',
      audioUrl: null,
      rawName: 'azan_12',
      assetPath: 'audio/azan_12.mpeg',
    ),
  ];

  static const List<PrePrayerSoundItem> prePrayerSounds = [
    PrePrayerSoundItem(
      id: 'prayer_name_voice',
      name: 'تنبيه باسم كل صلاة (بدون إنترنت)',
      description: 'نداء صوتي عربي واضح ومميز (اقتربت صلاة الفجر / الظهر / العصر / المغرب / العشاء) يعمل أوفلاين',
      audioUrl: null,
      rawName: 'prayer_name_voice',
      assetPath: 'audio/pre_prayer_dhuhr.mp3',
      supportsFajr: true,
    ),
    PrePrayerSoundItem(
      id: 'fajr_dedicated',
      name: 'نداء الفجر المخصص',
      description: 'تنبيه خاص لصلاة الفجر لإيقاظك بهدوء وخشوع',
      audioUrl: null,
      rawName: 'fagr',
      assetPath: 'audio/fagr.mp3',
      isFajrOnly: true,
      supportsFajr: true,
    ),
    PrePrayerSoundItem(
      id: 'takbeer_gentle',
      name: 'تكبيرات هادئة محفزة للوضوء',
      description: 'الله أكبر الله أكبر بصوت وقور يوقظ الهمة للاستعداد والوضوء',
      audioUrl:
          'https://raw.githubusercontent.com/AalianKhan/adhans/master/adhan_fajr.mp3',
      rawName: 'quran_bismillah',
      assetPath: 'audio/quran_bismillah.mp3',
    ),
    PrePrayerSoundItem(
      id: 'athan_makkah_short',
      name: 'مقطع من أذان الحرم المكي',
      description: 'افتتاحية أذان مكة المكرمة للتذكير بدنو الصلاة',
      audioUrl:
          'https://raw.githubusercontent.com/AalianKhan/adhans/master/adhan.mp3',
      rawName: 'azan',
      assetPath: 'audio/azan.mp3',
    ),
    PrePrayerSoundItem(
      id: 'takbeer_fajr_kuwait',
      name: 'تكبيرة واستعداد فجري خاشع',
      description: 'صوت ندي خاشع للاستيقاظ والوضوء قبل الأذان',
      audioUrl: '${_kiwifuBase}Adhan_Fajr_Kuwait_1_(أذان_الفجر_الكويت).mp3',
      rawName: 'quran_bismillah',
      assetPath: 'audio/quran_bismillah.mp3',
      isFajrOnly: true,
      supportsFajr: true,
    ),
    PrePrayerSoundItem(
      id: 'quran_tatmain_pre',
      name: '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾ (بدون إنترنت)',
      description: 'تلاوة قصيرة خاشعة بصوت الشيخ مشاري العفاسي',
      audioUrl: null,
      rawName: 'quran_tatmain',
      assetPath: 'audio/quran_tatmain.mp3',
    ),
    PrePrayerSoundItem(
      id: 'quran_bismillah_pre',
      name: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ (بدون إنترنت)',
      description: 'افتتاحية مباركة للتنبيه قبل الصلاة بصوت العفاسي',
      audioUrl: null,
      rawName: 'quran_bismillah',
      assetPath: 'audio/quran_bismillah.mp3',
    ),
    PrePrayerSoundItem(
      id: 'wudu_water',
      name: 'نغمة سكينة وتنبيه هادئة (بدون إنترنت)',
      description: 'نغمة إيحائية ببركة الطهور وتجديد الوضوء بهدوء',
      audioUrl: null,
      rawName: 'tone_serene',
      assetPath: 'audio/tone_serene.wav',
    ),
    PrePrayerSoundItem(
      id: 'system_default',
      name: 'نغمة الهاتف الافتراضية',
      description: 'صوت التنبيه المعتاد لهاتفك بدون صوت أذان',
      audioUrl: null,
      rawName: 'system',
      assetPath: null,
    ),
  ];

  static AzanVoiceItem findVoiceById(String id) {
    return voices.firstWhere(
      (v) => v.id == id,
      orElse: () => voices.first,
    );
  }

  static PrePrayerSoundItem findPreSoundById(String id) {
    return prePrayerSounds.firstWhere(
      (s) => s.id == id,
      orElse: () => prePrayerSounds.first,
    );
  }
}
