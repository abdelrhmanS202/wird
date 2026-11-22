class AzanVoiceItem {
  final String id;
  final String name;
  final String reciter;
  final String location;
  final String audioUrl;

  const AzanVoiceItem({
    required this.id,
    required this.name,
    required this.reciter,
    required this.location,
    required this.audioUrl,
  });
}

class PrePrayerSoundItem {
  final String id;
  final String name;
  final String description;
  final String? audioUrl;

  const PrePrayerSoundItem({
    required this.id,
    required this.name,
    required this.description,
    this.audioUrl,
  });
}

class AzanVoicesCatalog {
  static const List<AzanVoiceItem> voices = [
    AzanVoiceItem(
      id: 'makkah',
      name: 'أذان الحرم المكي الشريف',
      reciter: 'الشيخ علي بن أحمد ملا',
      location: 'مكة المكرمة',
      audioUrl:
          'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/Ali_Ibn_Ahmad_Mala_1_-_Al_Haram_Al_Maki_(علي_بن_أحمد_ملا_-_الحرم_المكي).mp3',
    ),
    AzanVoiceItem(
      id: 'madinah',
      name: 'أذان المسجد النبوي الشريف',
      reciter: 'الشيخ عبد المجيد السريحي',
      location: 'المدينة المنورة',
      audioUrl:
          'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/Adhan_Al_Haram_Al_Madani_-_Al_Madinah_1_(أذان_الحرم_المدني_-_المدينة_المنورة).mp3',
    ),
    AzanVoiceItem(
      id: 'refaat',
      name: 'الأذان المصري التراثي الخالد',
      reciter: 'الشيخ محمد رفعت',
      location: 'القاهرة، مصر',
      audioUrl:
          'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/Muhammad_Refaat_-_Cairo_(محمد_رفعت_-_القاهرة).mp3',
    ),
    AzanVoiceItem(
      id: 'abdulbasit',
      name: 'أذان المسجد الأقصى المبارك ومصر',
      reciter: 'الشيخ عبد الباسط عبد الصمد',
      location: 'مصر / القدس',
      audioUrl:
          'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/Abdulbasit_Abdusamad_1_-_Egypt_(عبد_الباسط_عبد_الصمد_-_مصر).mp3',
    ),
    AzanVoiceItem(
      id: 'alafasy',
      name: 'الأذان الكويتي العذب',
      reciter: 'الشيخ مشاري راشد العفاسي',
      location: 'الكويت',
      audioUrl:
          'https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/Mishary_Rashid_Alafasy_1_-_Kuwait_(مشاري_راشد_العفاسي_-_الكويت).mp3',
    ),
  ];

  static const List<PrePrayerSoundItem> prePrayerSounds = [
    PrePrayerSoundItem(
      id: 'takbeer_gentle',
      name: 'تكبيرات هادئة محفزة للوضوء',
      description: 'الله أكبر الله أكبر بصوت وقور يوقظ الهمة للاستعداد والوضوء',
      audioUrl:
          'https://raw.githubusercontent.com/AalianKhan/adhans/master/adhan_fajr.mp3',
    ),
    PrePrayerSoundItem(
      id: 'athan_makkah_short',
      name: 'مقطع من أذان الحرم المكي',
      description: 'افتتاحية أذان مكة المكرمة للتذكير بدنو الصلاة',
      audioUrl:
          'https://raw.githubusercontent.com/AalianKhan/adhans/master/adhan.mp3',
    ),
    PrePrayerSoundItem(
      id: 'wudu_water',
      name: 'خرير ماء ودقات تسبيح هادئة',
      description: 'نغمة إيحائية ببركة الطهور وتجديد الوضوء بهدوء',
      audioUrl: null, // Plays local gentle tone
    ),
    PrePrayerSoundItem(
      id: 'system_default',
      name: 'نغمة الهاتف الافتراضية',
      description: 'صوت الإشعارات المعتاد لهاتفك بدون صوت أذان',
      audioUrl: null,
    ),
  ];
}
