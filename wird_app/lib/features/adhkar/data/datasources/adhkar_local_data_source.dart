import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/dhikr_model.dart';
import 'adhkar_embedded_data.dart';

class AdhkarLocalDataSource {
  static final AdhkarLocalDataSource instance = AdhkarLocalDataSource._internal();
  factory AdhkarLocalDataSource() => instance;
  AdhkarLocalDataSource._internal();

  List<DhikrItem>? _cachedAdhkar;
  Map<String, AdhkarPlaylistInfo>? _cachedPlaylists;

  Future<void> init({bool forceRefresh = false}) async {
    if (_cachedAdhkar != null && _cachedAdhkar!.length >= 79 && !forceRefresh) return;
    try {
      String jsonStr;
      try {
        jsonStr = await rootBundle.loadString('assets/data/adhkar.json');
        final testData = json.decode(jsonStr) as Map<String, dynamic>;
        final list = testData['adhkar'] as List<dynamic>? ?? [];
        if (list.length < 79) {
          debugPrint('⚠️ [AdhkarDataSource] Asset bundle contains only ${list.length} items. Using embedded full dataset (79 items).');
          jsonStr = kEmbeddedAdhkarJson;
        }
      } catch (assetErr) {
        debugPrint('⚠️ [AdhkarDataSource] rootBundle failed ($assetErr). Using embedded full dataset.');
        jsonStr = kEmbeddedAdhkarJson;
      }

      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final rawList = data['adhkar'] as List<dynamic>? ?? [];
      _cachedAdhkar = rawList
          .map((item) => DhikrItem.fromJson(item as Map<String, dynamic>))
          .toList();

      final rawPlaylists = data['playlists'] as Map<String, dynamic>? ?? {};
      _cachedPlaylists = rawPlaylists.map(
        (key, value) => MapEntry(
          key,
          AdhkarPlaylistInfo.fromJson(value as Map<String, dynamic>),
        ),
      );

      debugPrint('✅ [AdhkarDataSource] تم تحميل ${_cachedAdhkar!.length} ذكراً بنجاح في الذاكرة.');
    } catch (e, stack) {
      debugPrint('❌ [AdhkarDataSource] خطأ أثناء قراءة الأذكار: $e\n$stack');
      if (_cachedAdhkar == null) {
        _cachedAdhkar = [];
        _cachedPlaylists = {};
      }
    }
  }

  Future<List<DhikrItem>> getAdhkarByCategory(String category) async {
    await init();
    var list = <DhikrItem>[];
    if (category == 'sabah') {
      list = _cachedAdhkar!
          .where((d) => d.category == 'sabah' || d.category == 'both')
          .toList();
    } else if (category == 'masaa') {
      list = _cachedAdhkar!
          .where((d) => d.category == 'masaa' || d.category == 'both')
          .toList();
    } else {
      list = _cachedAdhkar!
          .where((d) => d.category == category)
          .toList();
    }

    if (list.isEmpty) {
      debugPrint('⚠️ [AdhkarDataSource] لم يُعثر على أذكار للقسم: "$category"، جاري إعادة التحميل الإجباري من البيانات المضمنة...');
      await init(forceRefresh: true);
      if (category == 'sabah') {
        list = _cachedAdhkar!
            .where((d) => d.category == 'sabah' || d.category == 'both')
            .toList();
      } else if (category == 'masaa') {
        list = _cachedAdhkar!
            .where((d) => d.category == 'masaa' || d.category == 'both')
            .toList();
      } else {
        list = _cachedAdhkar!
            .where((d) => d.category == category)
            .toList();
      }
    }

    debugPrint('📌 [AdhkarDataSource] القسم المستدعى: "$category" -> عدد الأذكار: ${list.length}');
    return list;
  }

  Future<List<DhikrItem>> getSabahAdhkar() async => getAdhkarByCategory('sabah');

  Future<List<DhikrItem>> getMasaaAdhkar() async => getAdhkarByCategory('masaa');

  Future<AdhkarPlaylistInfo?> getPlaylist(String category) async {
    await init();
    return _cachedPlaylists?[category];
  }
}
