class SurahInfo {
  final int number;
  final String name;
  final String revelationType;
  final int ayahCount;
  final int startPage;

  const SurahInfo({
    required this.number,
    required this.name,
    required this.revelationType,
    required this.ayahCount,
    required this.startPage,
  });
}

class AyahItem {
  final int number;
  final int numberInSurah;
  final String text;
  final int page;
  final int juz;
  final String surahName;
  final String tafsir;
  final int? surahNumber;

  const AyahItem({
    required this.number,
    required this.numberInSurah,
    required this.text,
    required this.page,
    required this.juz,
    required this.surahName,
    required this.tafsir,
    this.surahNumber,
  });
}
