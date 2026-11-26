import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wird_model.dart';

abstract class WirdLocalDataSource {
  Future<List<WirdModel>> getCachedWirds();
  Future<void> cacheWirds(List<WirdModel> wirds);
  Future<void> clearCachedWirds();
}

const String cachedWirdsKey = 'CACHED_USER_WIRDS';

class WirdLocalDataSourceImpl implements WirdLocalDataSource {
  final SharedPreferences sharedPreferences;

  WirdLocalDataSourceImpl({required this.sharedPreferences});

  List<WirdModel> _deduplicate(List<WirdModel> wirds) {
    final seen = <String>{};
    final result = <WirdModel>[];
    for (final w in wirds) {
      if (w.id == 102 || w.title == 'سلسلة نافعة على يوتيوب') continue;
      final type = w.type.toLowerCase().trim();
      final title = w.title.toLowerCase().trim();
      // Group core types together so duplicates can never exist
      final key = ['quran', 'adhkar', 'hadith', 'sleep', 'reading'].contains(type)
          ? type
          : '$type:$title';
      if (!seen.contains(key)) {
        seen.add(key);
        result.add(w);
      }
    }
    return result;
  }

  @override
  Future<List<WirdModel>> getCachedWirds() async {
    final str = sharedPreferences.getString(cachedWirdsKey);
    if (str != null) {
      try {
        final list = json.decode(str) as List<dynamic>;
        final models = list
            .map((e) => WirdModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return _deduplicate(models);
      } catch (_) {}
    }
    // Clean slate for new user/guest: start with an empty list
    await cacheWirds([]);
    return [];
  }

  @override
  Future<void> cacheWirds(List<WirdModel> wirds) async {
    final uniqueWirds = _deduplicate(wirds);
    final jsonList = uniqueWirds.map((w) => w.toJson()).toList();
    await sharedPreferences.setString(cachedWirdsKey, json.encode(jsonList));
  }

  @override
  Future<void> clearCachedWirds() async {
    await sharedPreferences.remove(cachedWirdsKey);
  }
}
