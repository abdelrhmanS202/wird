import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wird_model.dart';

abstract class WirdLocalDataSource {
  Future<List<WirdModel>> getCachedWirds();
  Future<void> cacheWirds(List<WirdModel> wirds);
}

const String cachedWirdsKey = 'CACHED_USER_WIRDS';

class WirdLocalDataSourceImpl implements WirdLocalDataSource {
  final SharedPreferences sharedPreferences;

  WirdLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<List<WirdModel>> getCachedWirds() async {
    final str = sharedPreferences.getString(cachedWirdsKey);
    if (str != null) {
      final list = json.decode(str) as List<dynamic>;
      return list.map((e) => WirdModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    // Default starter wirds if empty!
    final defaultList = [
      const WirdModel(
        id: 101,
        title: 'ورد القرآن الكريم (5 صفحات)',
        type: 'quran',
        scheduleType: 'fixed_time',
        fixedTime: '06:00',
        targetUnits: 5,
        unitLabel: 'صفحات',
        frequency: 'daily',
        currentPage: 1,
      ),
      const WirdModel(
        id: 102,
        title: 'سلسلة نافعة على يوتيوب',
        type: 'youtube',
        scheduleType: 'prayer_linked',
        prayerName: 'العصر',
        offsetMinutes: 20,
        targetUnits: 1,
        unitLabel: 'فيديو',
        frequency: 'daily',
        mediaLink: 'https://www.youtube.com',
      ),
      const WirdModel(
        id: 103,
        title: 'أذكار الصباح والمساء',
        type: 'custom',
        scheduleType: 'fixed_time',
        fixedTime: '07:30',
        targetUnits: 1,
        unitLabel: 'جلسة ذكر',
        frequency: 'daily',
      ),
    ];
    await cacheWirds(defaultList);
    return defaultList;
  }

  @override
  Future<void> cacheWirds(List<WirdModel> wirds) async {
    final jsonList = wirds.map((w) => w.toJson()).toList();
    await sharedPreferences.setString(cachedWirdsKey, json.encode(jsonList));
  }
}
