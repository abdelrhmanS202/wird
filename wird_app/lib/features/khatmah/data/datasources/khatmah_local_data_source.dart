import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/khatmah_model.dart';

abstract class KhatmahLocalDataSource {
  Future<KhatmahModel> getLastKhatmah();
  Future<void> cacheKhatmah(KhatmahModel model);
  Future<List<KhatmahModel>> getAllKhatmahs();
  Future<void> saveAllKhatmahs(List<KhatmahModel> list);
  Future<KhatmahModel> setActiveKhatmah(int id);
  Future<void> deleteKhatmah(int id);
}

const String cachedKhatmahKey = 'CACHED_CURRENT_KHATMAH';
const String cachedAllKhatmahsKey = 'CACHED_ALL_KHATMAHS';

class KhatmahLocalDataSourceImpl implements KhatmahLocalDataSource {
  final SharedPreferences sharedPreferences;

  KhatmahLocalDataSourceImpl({required this.sharedPreferences});

  KhatmahModel get _defaultKhatmah => KhatmahModel(
        id: 1,
        title: 'الختمة الأولى (30 يوماً)',
        targetDays: 30,
        startPage: 1,
        currentPage: 1,
        dailyTargetPages: 20, // 604 / 30 ~ 20 pages/day
        startDate: DateTime.now(),
        expectedEndDate: DateTime.now().add(const Duration(days: 30)),
        isCompleted: false,
        bonusPages: 0,
      );

  @override
  Future<KhatmahModel> getLastKhatmah() async {
    final jsonString = sharedPreferences.getString(cachedKhatmahKey);
    if (jsonString != null) {
      try {
        return KhatmahModel.fromJson(json.decode(jsonString) as Map<String, dynamic>);
      } catch (_) {}
    }

    final all = await getAllKhatmahs();
    final active = all.firstWhere(
      (k) => k.isActive,
      orElse: () => all.firstWhere((k) => !k.isCompleted, orElse: () => all.first),
    );
    await cacheKhatmah(active);
    return active;
  }

  @override
  Future<void> cacheKhatmah(KhatmahModel model) async {
    final success = await sharedPreferences.setString(
      cachedKhatmahKey,
      json.encode(model.toJson()),
    );
    if (!success) {
      throw const CacheException('فشل في حفظ بيانات الختمة محلياً');
    }

    // Also update in all khatmahs list
    final all = await getAllKhatmahs();
    final index = all.indexWhere((k) => k.id == model.id);
    if (index >= 0) {
      all[index] = model;
    } else {
      all.insert(0, model);
    }
    await saveAllKhatmahs(all);
  }

  @override
  Future<List<KhatmahModel>> getAllKhatmahs() async {
    final jsonString = sharedPreferences.getString(cachedAllKhatmahsKey);
    if (jsonString != null) {
      try {
        final List<dynamic> decoded = json.decode(jsonString) as List<dynamic>;
        final list = decoded.map((e) => KhatmahModel.fromJson(e as Map<String, dynamic>)).toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }

    final defaultList = [_defaultKhatmah];
    await saveAllKhatmahs(defaultList);
    return defaultList;
  }

  @override
  Future<void> saveAllKhatmahs(List<KhatmahModel> list) async {
    final jsonString = json.encode(list.map((e) => e.toJson()).toList());
    await sharedPreferences.setString(cachedAllKhatmahsKey, jsonString);
  }

  @override
  Future<KhatmahModel> setActiveKhatmah(int id) async {
    final all = await getAllKhatmahs();
    KhatmahModel? newActive;
    final updatedList = all.map((k) {
      if (k.id == id) {
        newActive = k.copyWith(isActive: true);
        return newActive!;
      } else {
        return k.copyWith(isActive: false);
      }
    }).toList();

    if (newActive != null) {
      await saveAllKhatmahs(updatedList);
      await sharedPreferences.setString(
        cachedKhatmahKey,
        json.encode(newActive!.toJson()),
      );
      return newActive!;
    }
    throw const CacheException('الختمة غير موجودة محلياً');
  }

  @override
  Future<void> deleteKhatmah(int id) async {
    final all = await getAllKhatmahs();
    all.removeWhere((k) => k.id == id);
    if (all.isEmpty) {
      all.add(_defaultKhatmah);
    }
    await saveAllKhatmahs(all);

    final current = await getLastKhatmah();
    if (current.id == id) {
      await cacheKhatmah(all.first);
    }
  }
}
