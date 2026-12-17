class HijriDate {
  final int year;
  final int month;
  final int day;

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  bool get isWhiteDay => day == 13 || day == 14 || day == 15;
  bool get isArafah => month == 12 && day == 9;
  bool get isAshura => month == 1 && (day == 9 || day == 10);

  String get monthArabicName {
    const names = [
      'محرم',
      'صفر',
      'ربيع الأول',
      'ربيع الآخر',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبان',
      'رمضان',
      'شوال',
      'ذو القعدة',
      'ذو الحجة',
    ];
    return names[(month - 1).clamp(0, 11)];
  }
}

/// Pure-Dart Kuwaiti/Tabular Hijri calendar converter for fast offline scheduling.
class HijriDateHelper {
  HijriDateHelper._();

  static HijriDate fromGregorian(DateTime date) {
    final g = DateTime(date.year, date.month, date.day);
    int day = g.day;
    int month = g.month;
    int year = g.year;

    int m = month;
    int y = year;
    if (m < 3) {
      y -= 1;
      m += 12;
    }

    int a = (y / 100).floor();
    int b = 2 - a + (a / 4).floor();
    if (y < 1583) b = 0;
    if (y == 1582) {
      if (m > 10) b = -10;
      if (m == 10) {
        b = 0;
        if (day > 4) b = -10;
      }
    }

    final jd = (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + day + b - 1524;

    const iyear = 10631.0 / 30.0;
    const epochAstro = 1948084;
    const shift1 = 8.01 / 60.0;

    int z = jd - epochAstro;
    final cyc = (z / 10631.0).floor();
    z = z - 10631 * cyc;
    final j = ((z - shift1) / iyear).floor();
    final iy = 30 * cyc + j;
    z = z - (j * iyear + shift1).floor();
    int im = ((z + 28.5001) / 29.5).floor();
    if (im == 13) im = 12;
    final id = z - (29.5001 * im - 29).floor();

    return HijriDate(
      year: iy,
      month: im.clamp(1, 12),
      day: id.clamp(1, 30),
    );
  }
}
