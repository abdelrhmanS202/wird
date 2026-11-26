import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/hadith_item_model.dart';

class HadithLocalDataSource {
  static final HadithLocalDataSource instance = HadithLocalDataSource._internal();
  factory HadithLocalDataSource() => instance;
  HadithLocalDataSource._internal();

  List<HadithItemModel>? _cachedHadiths;

  Future<void> init() async {
    if (_cachedHadiths != null) return;
    try {
      final jsonStr = await rootBundle.loadString('assets/data/hadith_riyad.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      final rawList = data['hadiths'] as List<dynamic>? ?? [];
      _cachedHadiths = rawList
          .map((item) => HadithItemModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      _cachedHadiths = [];
    }
  }

  Future<List<HadithItemModel>> getAllHadiths() async {
    await init();
    return _cachedHadiths ?? [];
  }

  Future<List<HadithItemModel>> getDailyTargetHadiths({int startNumber = 1, int count = 3}) async {
    await init();
    final all = _cachedHadiths ?? [];
    if (all.isEmpty) return [];

    final startIndex = (startNumber - 1).clamp(0, all.length - 1);
    final endIndex = (startIndex + count).clamp(1, all.length);
    return all.sublist(startIndex, endIndex);
  }
}
