class AdhkarReciter {
  final String id;
  final String name;
  final String description;
  final String sabahAudioUrl;
  final String masaaAudioUrl;
  final String sabahYoutubeUrl;
  final String masaaYoutubeUrl;

  const AdhkarReciter({
    required this.id,
    required this.name,
    required this.description,
    required this.sabahAudioUrl,
    required this.masaaAudioUrl,
    required this.sabahYoutubeUrl,
    required this.masaaYoutubeUrl,
  });

  String getAudioUrl(String category) {
    return category == 'masaa' ? masaaAudioUrl : sabahAudioUrl;
  }

  String getYoutubeUrl(String category) {
    return category == 'masaa' ? masaaYoutubeUrl : sabahYoutubeUrl;
  }
}

const List<AdhkarReciter> kAdhkarReciters = [
  AdhkarReciter(
    id: 'alafasy',
    name: 'الشيخ مشاري راشد العفاسي',
    description: 'تسجيل استوديو خاشع بنقاء عالٍ',
    sabahAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_03.mp3',
    masaaAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_04.mp3',
    sabahYoutubeUrl: 'https://www.youtube.com/watch?v=kYJv-j27Nfs',
    masaaYoutubeUrl: 'https://www.youtube.com/watch?v=Fp6g0ZJ5qF8',
  ),
  AdhkarReciter(
    id: 'ghamdi',
    name: 'الشيخ سعد الغامدي',
    description: 'تلاوة هادئة ومتقنة تبعث السكينة',
    sabahAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_09.mp3',
    masaaAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_10.mp3',
    sabahYoutubeUrl: 'https://www.youtube.com/watch?v=l_tZpD3m5O8',
    masaaYoutubeUrl: 'https://www.youtube.com/watch?v=W3a4Fj5d7nI',
  ),
  AdhkarReciter(
    id: 'abbad',
    name: 'الشيخ فارس عباد',
    description: 'تلاوة ندية محببة وواضحة مخارج الحروف',
    sabahAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_05.mp3',
    masaaAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_06.mp3',
    sabahYoutubeUrl: 'https://www.youtube.com/watch?v=j3v7d6P2G9I',
    masaaYoutubeUrl: 'https://www.youtube.com/watch?v=3g8K1tW1e7c',
  ),
  AdhkarReciter(
    id: 'jibril',
    name: 'الشيخ محمد جبريل',
    description: 'قراءة خاشعة ومؤثرة تلامس القلوب',
    sabahAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_07.mp3',
    masaaAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_08.mp3',
    sabahYoutubeUrl: 'https://www.youtube.com/watch?v=4x2jG8Gg4yM',
    masaaYoutubeUrl: 'https://www.youtube.com/watch?v=mG0tWk1c7i4',
  ),
  AdhkarReciter(
    id: 'qatami',
    name: 'الشيخ ناصر القطامي',
    description: 'أذكار اليوم والليلة بنبرة وقورة وعذبة',
    sabahAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_02.mp3',
    masaaAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_02.mp3',
    sabahYoutubeUrl: 'https://www.youtube.com/watch?v=hOtx2B5YmCg',
    masaaYoutubeUrl: 'https://www.youtube.com/watch?v=5rE7j7dF92g',
  ),
  AdhkarReciter(
    id: 'otaibi',
    name: 'الشيخ سلمان العتيبي',
    description: 'صوت شجي مبكٍ وأداء متميز',
    sabahAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_25_3tibi-saba7.mp3',
    masaaAudioUrl: 'https://archive.org/download/way2sona_20160320_2316/athkar_04.mp3',
    sabahYoutubeUrl: 'https://www.youtube.com/watch?v=3u_x3s8a9K8',
    masaaYoutubeUrl: 'https://www.youtube.com/watch?v=xZpY1_f7oP4',
  ),
];
