import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hadith_item_model.dart';

class HadithRemoteDataSource {
  static final HadithRemoteDataSource instance = HadithRemoteDataSource._internal();
  factory HadithRemoteDataSource() => instance;
  HadithRemoteDataSource._internal();

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 7),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/json',
      },
    ),
  );

  static const String _cdnBaseUrl = 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';

  String _getEditionSlug(String bookId) {
    switch (bookId) {
      case 'nawawi_40':
        return 'ara-nawawi.min.json';
      case 'bukhari_muslim':
      case 'bukhari':
        return 'ara-bukhari1.min.json';
      case 'muslim':
        return 'ara-muslim.min.json';
      default:
        return 'ara-nawawi.min.json';
    }
  }

  /// Fetches hadiths for a book from the CDN with SharedPreferences caching
  Future<List<HadithItemModel>?> fetchBookHadiths(String bookId) async {
    // 1. Nawawi 40 has 100% complete rich local data; avoid remote override
    if (bookId == 'nawawi_40') {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'hadith_book_cache_$bookId';

    // 1. Check local cache first for instant load
    final cachedJson = prefs.getString(cacheKey);
    if (cachedJson != null && cachedJson.isNotEmpty) {
      try {
        final List<dynamic> decoded = json.decode(cachedJson) as List<dynamic>;
        if (decoded.isNotEmpty) {
          debugPrint('⚡ [HadithRemoteDataSource] Loaded ${decoded.length} hadiths for $bookId from local cache.');
          return decoded.map((e) => HadithItemModel.fromJson(e as Map<String, dynamic>)).toList();
        }
      } catch (e) {
        debugPrint('⚠️ [HadithRemoteDataSource] Cache parse error: $e');
      }
    }

    // 2. Fetch from CDN
    final filename = _getEditionSlug(bookId);
    final url = '$_cdnBaseUrl/$filename';

    try {
      debugPrint('🌐 [HadithRemoteDataSource] Fetching from CDN: $url');
      final response = await _dio.get<String>(url);

      if (response.statusCode == 200 && response.data != null) {
        final data = json.decode(response.data!) as Map<String, dynamic>;
        final rawHadiths = data['hadiths'] as List<dynamic>? ?? [];

        final List<HadithItemModel> parsedList = [];
        for (final item in rawHadiths) {
          final num = item['hadithnumber'] as int? ?? (parsedList.length + 1);
          final fullText = (item['text'] as String? ?? '').replaceAll('\n', ' ').trim();
          if (fullText.isEmpty) continue;

          // Parse takhrij & narrator if available
          String takhrij = 'رواه أئمة الحديث بالأسانيد الصحيحة';
          String narrator = 'عَنْ صَحَابِيٍّ جَلِيلٍ رَضِيَ اللَّهُ عَنْهُ';
          String body = fullText;

          final bracketIndex = fullText.lastIndexOf('[');
          if (bracketIndex != -1 && bracketIndex > fullText.length - 120) {
            takhrij = fullText.substring(bracketIndex).replaceAll(RegExp(r'[\[\]<br>]'), '').trim();
            body = fullText.substring(0, bracketIndex).trim();
          }

          final qalaIndex = body.indexOf('قَالَ:');
          final splitIndex = qalaIndex != -1 ? qalaIndex + 5 : -1;
          if (splitIndex != -1 && splitIndex < 100) {
            narrator = body.substring(0, splitIndex).trim();
            body = body.substring(splitIndex).trim();
          }

          parsedList.add(
            HadithItemModel(
              id: '${bookId}_$num',
              number: num,
              book: bookId,
              chapter: 'حديث شريف رقم $num',
              narrator: narrator,
              text: body,
              takhrij: takhrij,
              explanation: 'حديث نبوي شريف موثق من أمهات كتب السنة النبوية، فيه توجيه نبوي كريم وإرشاد لصلاح الدين والدنيا.',
            ),
          );

          // Cap Bukhari / Muslim remote list to 150 items to keep memory lightweight
          if (parsedList.length >= 150) break;
        }

        if (parsedList.isNotEmpty) {
          // Cache to SharedPreferences
          final jsonToCache = json.encode(parsedList.map((h) => {
            'id': h.id,
            'number': h.number,
            'book': h.book,
            'chapter': h.chapter,
            'narrator': h.narrator,
            'text': h.text,
            'takhrij': h.takhrij,
            'explanation': h.explanation,
          }).toList());
          await prefs.setString(cacheKey, jsonToCache);
          debugPrint('✅ [HadithRemoteDataSource] Cached ${parsedList.length} hadiths for $bookId.');
          return parsedList;
        }
      }
    } catch (e) {
      debugPrint('⚠️ [HadithRemoteDataSource] Remote fetch error ($e). Falling back to local data.');
    }

    return null;
  }
}
