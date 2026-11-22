class CityLocation {
  final String name;
  final double latitude;
  final double longitude;

  const CityLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

class GovernorateLocation {
  final String name;
  final List<CityLocation> cities;

  const GovernorateLocation({
    required this.name,
    required this.cities,
  });
}

class EgyptLocations {
  static const List<GovernorateLocation> governorates = [
    GovernorateLocation(
      name: 'الشرقية',
      cities: [
        CityLocation(name: 'العاشر من رمضان', latitude: 30.2994, longitude: 31.7431),
        CityLocation(name: 'الزقازيق', latitude: 30.5877, longitude: 31.5020),
        CityLocation(name: 'بلبيس', latitude: 30.4194, longitude: 31.5622),
        CityLocation(name: 'فاقوس', latitude: 30.7303, longitude: 31.7969),
        CityLocation(name: 'منيا القمح', latitude: 30.5186, longitude: 31.3444),
        CityLocation(name: 'أبو حماد', latitude: 30.5731, longitude: 31.6747),
        CityLocation(name: 'ههيا', latitude: 30.6694, longitude: 31.5919),
        CityLocation(name: 'أبو كبير', latitude: 30.7258, longitude: 31.6711),
        CityLocation(name: 'الحسينية', latitude: 30.8617, longitude: 31.9189),
        CityLocation(name: 'ديرب نجم', latitude: 30.7547, longitude: 31.4558),
      ],
    ),
    GovernorateLocation(
      name: 'القاهرة',
      cities: [
        CityLocation(name: 'القاهرة (وسط البلد)', latitude: 30.0444, longitude: 31.2357),
        CityLocation(name: 'مدينة نصر', latitude: 30.0566, longitude: 31.3487),
        CityLocation(name: 'التجمع الخامس / القاهرة الجديدة', latitude: 30.0074, longitude: 31.4913),
        CityLocation(name: 'المعادي', latitude: 29.9602, longitude: 31.2569),
        CityLocation(name: 'مصر الجديدة', latitude: 30.0914, longitude: 31.3236),
        CityLocation(name: 'حلوان', latitude: 29.8414, longitude: 31.3008),
        CityLocation(name: 'مدينة الشروق', latitude: 30.1444, longitude: 31.6214),
        CityLocation(name: 'مدينة بدر', latitude: 30.1389, longitude: 31.7167),
      ],
    ),
    GovernorateLocation(
      name: 'الجيزة',
      cities: [
        CityLocation(name: 'الجيزة', latitude: 30.0131, longitude: 31.2089),
        CityLocation(name: '6 أكتوبر', latitude: 29.9737, longitude: 30.9529),
        CityLocation(name: 'الشيخ زايد', latitude: 30.0633, longitude: 30.9886),
        CityLocation(name: 'الدقي والمهندسين', latitude: 30.0381, longitude: 31.2124),
        CityLocation(name: 'الهرم وفيصل', latitude: 29.9897, longitude: 31.1492),
        CityLocation(name: 'الحوامدية والبدرشين', latitude: 29.8978, longitude: 31.2611),
      ],
    ),
    GovernorateLocation(
      name: 'الإسكندرية',
      cities: [
        CityLocation(name: 'الإسكندرية', latitude: 31.2001, longitude: 29.9187),
        CityLocation(name: 'برج العرب', latitude: 30.9167, longitude: 29.5333),
        CityLocation(name: 'العجمي والهانوفيل', latitude: 31.1097, longitude: 29.7719),
        CityLocation(name: 'سيدي بشر وميامي', latitude: 31.2625, longitude: 30.0033),
      ],
    ),
    GovernorateLocation(
      name: 'القليوبية',
      cities: [
        CityLocation(name: 'بنها', latitude: 30.4660, longitude: 31.1853),
        CityLocation(name: 'شبرا الخيمة', latitude: 30.1286, longitude: 31.2422),
        CityLocation(name: 'العبور', latitude: 30.2294, longitude: 31.4689),
        CityLocation(name: 'طوخ', latitude: 30.3544, longitude: 31.1997),
        CityLocation(name: 'قليوب', latitude: 30.1794, longitude: 31.2069),
      ],
    ),
    GovernorateLocation(
      name: 'الدقهلية',
      cities: [
        CityLocation(name: 'المنصورة', latitude: 31.0409, longitude: 31.3785),
        CityLocation(name: 'ميت غمر', latitude: 30.7192, longitude: 31.2583),
        CityLocation(name: 'السنبلاوين', latitude: 30.8778, longitude: 31.4722),
        CityLocation(name: 'طلخا', latitude: 31.0544, longitude: 31.3756),
        CityLocation(name: 'بلقاس', latitude: 31.2333, longitude: 31.3667),
      ],
    ),
    GovernorateLocation(
      name: 'الغربية',
      cities: [
        CityLocation(name: 'طنطا', latitude: 30.7865, longitude: 31.0004),
        CityLocation(name: 'المحلة الكبرى', latitude: 30.9706, longitude: 31.1669),
        CityLocation(name: 'زفتى', latitude: 30.7125, longitude: 31.2436),
        CityLocation(name: 'كفر الزيات', latitude: 30.8258, longitude: 30.8142),
      ],
    ),
    GovernorateLocation(
      name: 'المنوفية',
      cities: [
        CityLocation(name: 'شبين الكوم', latitude: 30.5522, longitude: 31.0094),
        CityLocation(name: 'قويسنا', latitude: 30.5622, longitude: 31.1444),
        CityLocation(name: 'منوف', latitude: 30.4661, longitude: 30.9328),
        CityLocation(name: 'مدينة السادات', latitude: 30.3775, longitude: 30.5289),
        CityLocation(name: 'أشمون', latitude: 30.2975, longitude: 30.9786),
      ],
    ),
    GovernorateLocation(
      name: 'مدن القناة وسيناء',
      cities: [
        CityLocation(name: 'بورسعيد', latitude: 31.2653, longitude: 32.3019),
        CityLocation(name: 'الإسماعيلية', latitude: 30.5965, longitude: 32.2715),
        CityLocation(name: 'السويس', latitude: 29.9668, longitude: 32.5498),
        CityLocation(name: 'شرم الشيخ', latitude: 27.9158, longitude: 34.3299),
        CityLocation(name: 'العريش', latitude: 31.1316, longitude: 33.8033),
      ],
    ),
    GovernorateLocation(
      name: 'مدن الصعيد',
      cities: [
        CityLocation(name: 'الفيوم', latitude: 29.3084, longitude: 30.8428),
        CityLocation(name: 'بني سويف', latitude: 29.0661, longitude: 31.0994),
        CityLocation(name: 'المنيا', latitude: 28.1099, longitude: 30.7503),
        CityLocation(name: 'أسيوط', latitude: 27.1783, longitude: 31.1859),
        CityLocation(name: 'سوهاج', latitude: 26.5569, longitude: 31.6948),
        CityLocation(name: 'قنا', latitude: 26.1551, longitude: 32.7160),
        CityLocation(name: 'الأقصر', latitude: 25.6872, longitude: 32.6396),
        CityLocation(name: 'أسوان', latitude: 24.0889, longitude: 32.8998),
      ],
    ),
    GovernorateLocation(
      name: 'المملكة العربية السعودية',
      cities: [
        CityLocation(name: 'مكة المكرمة', latitude: 21.3891, longitude: 39.8579),
        CityLocation(name: 'المدينة المنورة', latitude: 24.5247, longitude: 39.5692),
        CityLocation(name: 'الرياض', latitude: 24.7136, longitude: 46.6753),
        CityLocation(name: 'جدة', latitude: 21.4858, longitude: 39.1925),
      ],
    ),
  ];
}
