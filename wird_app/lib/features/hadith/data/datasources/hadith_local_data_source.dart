import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hadith_item_model.dart';
import 'hadith_embedded_data.dart';
import 'hadith_remote_data_source.dart';

Map<String, dynamic> _decodeHadithJson(String raw) =>
    json.decode(raw) as Map<String, dynamic>;

class HadithLocalDataSource {
  static final HadithLocalDataSource instance = HadithLocalDataSource._internal();
  factory HadithLocalDataSource() => instance;
  HadithLocalDataSource._internal();

  List<HadithItemModel>? _cachedHadiths;

  Future<void> init({bool forceRefresh = false}) async {
    if (_cachedHadiths != null && _cachedHadiths!.length >= 90 && !forceRefresh) return;
    try {
      Map<String, dynamic>? data;
      try {
        final jsonStr = await rootBundle.loadString('assets/data/hadith_riyad.json');
        final parsed = await compute(_decodeHadithJson, jsonStr);
        final list = parsed['hadiths'] as List<dynamic>? ?? [];
        if (list.length >= 90) {
          data = parsed;
        } else if (kDebugMode) {
          debugPrint('⚠️ [HadithDataSource] Asset bundle contains only ${list.length} hadiths. Using embedded full dataset.');
        }
      } catch (assetErr) {
        if (kDebugMode) {
          debugPrint('⚠️ [HadithDataSource] rootBundle failed ($assetErr). Using embedded full dataset.');
        }
      }

      final Map<String, dynamic> resolvedData =
          data ?? await compute<String, Map<String, dynamic>>(_decodeHadithJson, kEmbeddedHadithJson);
      final rawList = resolvedData['hadiths'] as List<dynamic>? ?? [];
      _cachedHadiths = rawList
          .map((item) => HadithItemModel.fromJson(item as Map<String, dynamic>))
          .toList();

      // 1. Invalidate any stale remote cache for books that now have rich verified local data
      try {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.containsKey('hadith_book_cache_nawawi_40')) {
          await prefs.remove('hadith_book_cache_nawawi_40');
        }
      } catch (_) {}

      if (kDebugMode) {
        debugPrint('✅ [HadithDataSource] تم تحميل ${_cachedHadiths!.length} حديثاً بنجاح.');
      }
    } catch (e, stack) {
      if (kDebugMode) {
        debugPrint('❌ [HadithDataSource] خطأ أثناء قراءة الأحاديث: $e\n$stack');
      }
      _cachedHadiths = [];
    }
  }

  Future<List<HadithItemModel>> getAllHadiths() async {
    await init();
    return _cachedHadiths ?? [];
  }

  Future<List<HadithItemModel>> getHadithsByBook(String bookId) async {
    await init();
    final all = _cachedHadiths ?? [];
    if (bookId == 'all') {
      return all;
    }

    // 1. Check local rich dataset first (contains verified full explanations)
    final filtered = all.where((h) {
      if (h.book == bookId) return true;
      if (h.id.startsWith('${bookId}_')) return true;
      if (bookId == 'nawawi_40' && (h.book == 'nawawi_40' || h.id.startsWith('nawawi_'))) return true;
      if (bookId == 'bukhari_muslim' && (h.book == 'bukhari_muslim' || h.id.startsWith('bukhari_'))) return true;
      if (bookId == 'adab_mufrad' && (h.book == 'adab_mufrad' || h.id.startsWith('adab_'))) return true;
      if (bookId == 'daily_wird' && (h.book == 'daily_wird' || h.id.startsWith('daily_'))) return true;
      if (bookId == 'riyad' && (h.book == 'riyad' || h.id.startsWith('riyad_'))) return true;
      return false;
    }).toList();

    debugPrint('📌 [HadithDataSource] الكتاب: "$bookId" -> عُثر محلياً على ${filtered.length} حديث');
    if (filtered.isNotEmpty) return filtered;

    // 2. Only if local list is empty, try remote CDN fetch
    try {
      final remoteList = await HadithRemoteDataSource.instance.fetchBookHadiths(bookId);
      if (remoteList != null && remoteList.isNotEmpty) {
        debugPrint('🌐 [HadithDataSource] تم جلب ${remoteList.length} حديثاً للكتاب "$bookId" من المصدر الموثوق.');
        return remoteList;
      }
    } catch (e) {
      debugPrint('⚠️ [HadithDataSource] Remote book fetch failed: $e');
    }

    return all;
  }

  Future<List<HadithItemModel>> getHadithsByTopic(String topicId) async {
    await init();
    final all = _cachedHadiths ?? [];
    if (topicId == 'all' || topicId == 'riyadh') {
      debugPrint('📌 [HadithDataSource] استرجاع كل الأحاديث -> ${all.length} حديث');
      return all;
    }
    final filtered = all.where((h) => h.topic == topicId).toList();
    debugPrint('📌 [HadithDataSource] تصنيف الحديث: "$topicId" -> ${filtered.length} حديث');
    return filtered;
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
