import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book_model.dart';

class ReadingLocalDataSource {
  ReadingLocalDataSource._();
  static final ReadingLocalDataSource instance = ReadingLocalDataSource._();

  List<BookModel>? _cachedBooks;

  static const String _prefActiveBookId = 'wird_active_book_id';
  static const String _prefActiveBookTitle = 'wird_active_book_title';
  static const String _prefActiveBookAuthor = 'wird_active_book_author';
  static const String _prefActiveBookTotalPages = 'wird_active_book_total_pages';
  static const String _prefActiveBookCurrentPage = 'wird_active_book_current_page';

  Future<List<BookModel>> getCuratedBooks() async {
    if (_cachedBooks != null && _cachedBooks!.isNotEmpty) {
      return _cachedBooks!;
    }
    try {
      final jsonStr = await rootBundle.loadString('assets/data/curated_books.json');
      final Map<String, dynamic> data = json.decode(jsonStr) as Map<String, dynamic>;
      final list = (data['curated_books'] as List<dynamic>? ?? [])
          .map((item) => BookModel.fromJson(item as Map<String, dynamic>))
          .toList();
      _cachedBooks = list;
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getActiveBookProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final title = prefs.getString(_prefActiveBookTitle);
    if (title == null || title.isEmpty) {
      // Default initial book
      final curated = await getCuratedBooks();
      if (curated.isNotEmpty) {
        final first = curated.first;
        return {
          'id': first.id,
          'title': first.title,
          'author': first.author,
          'totalPages': first.totalPages,
          'currentPage': 1,
        };
      }
      return {
        'id': 'book_1',
        'title': 'الداء والدواء',
        'author': 'ابن قيم الجوزية',
        'totalPages': 320,
        'currentPage': 1,
      };
    }

    return {
      'id': prefs.getString(_prefActiveBookId) ?? 'custom',
      'title': title,
      'author': prefs.getString(_prefActiveBookAuthor) ?? '',
      'totalPages': prefs.getInt(_prefActiveBookTotalPages) ?? 200,
      'currentPage': prefs.getInt(_prefActiveBookCurrentPage) ?? 1,
    };
  }

  Future<void> saveActiveBookProgress({
    required String id,
    required String title,
    required String author,
    required int totalPages,
    required int currentPage,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefActiveBookId, id);
    await prefs.setString(_prefActiveBookTitle, title);
    await prefs.setString(_prefActiveBookAuthor, author);
    await prefs.setInt(_prefActiveBookTotalPages, totalPages);
    await prefs.setInt(_prefActiveBookCurrentPage, currentPage);
  }
}
