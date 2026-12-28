import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/datasources/adhkar_local_data_source.dart';
import 'adhkar_state.dart';

class AdhkarCubit extends Cubit<AdhkarState> {
  final AdhkarLocalDataSource _dataSource;

  AdhkarCubit({AdhkarLocalDataSource? dataSource})
      : _dataSource = dataSource ?? AdhkarLocalDataSource.instance,
        super(AdhkarLoading());

  static const String _dailyStateKey = 'adhkar_daily_state_v2';

  String _todayDateStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Map<String, int> _readTodayCategoryCounts(SharedPreferences prefs, String category) {
    final today = _todayDateStr();
    final raw = prefs.getString(_dailyStateKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        if (decoded['date'] == today && decoded['categories'] is Map) {
          final cats = decoded['categories'] as Map;
          final catMap = cats[category];
          if (catMap is Map) {
            return catMap.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
          }
        }
      } catch (_) {}
    }
    return {};
  }

  Future<void> _persistCategoryCounts(String category, Map<String, int> counts) async {
    final prefs = await SharedPreferences.getInstance();
    final today = _todayDateStr();
    Map<String, dynamic> categories = {};
    final raw = prefs.getString(_dailyStateKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        if (decoded['date'] == today && decoded['categories'] is Map) {
          categories = Map<String, dynamic>.from(decoded['categories'] as Map);
        }
      } catch (_) {}
    }
    categories[category] = counts;
    await prefs.setString(_dailyStateKey, jsonEncode({
      'date': today,
      'categories': categories,
    }));
  }

  Future<void> loadCategory(String category) async {
    if (isClosed) return;
    if (kDebugMode) debugPrint('🚀 [AdhkarCubit] بدء تحميل أذكار: $category');
    emit(AdhkarLoading());
    try {
      final items = await _dataSource.getAdhkarByCategory(category);
      final playlist = await _dataSource.getPlaylist(category);
      if (isClosed) return;

      final prefs = await SharedPreferences.getInstance();
      if (isClosed) return;
      final savedCounts = _readTodayCategoryCounts(prefs, category);
      final remaining = <String, int>{};

      for (final item in items) {
        remaining[item.id] = savedCounts[item.id] ?? item.count;
      }

      emit(AdhkarLoaded(
        activeCategory: category,
        items: items,
        remainingCounts: remaining,
        playlistInfo: playlist,
      ));
    } catch (e, stack) {
      if (kDebugMode) debugPrint('❌ [AdhkarCubit] خطأ أثناء تحميل $category: $e\n$stack');
      if (!isClosed) emit(AdhkarError('حدث خطأ أثناء تحميل الأذكار: $e'));
    }
  }

  Future<void> switchCategory(String newCategory) async {
    await loadCategory(newCategory);
  }

  Future<void> decrementDhikr(String dhikrId) async {
    if (isClosed || state is! AdhkarLoaded) return;
    final loaded = state as AdhkarLoaded;
    final current = loaded.remainingCounts[dhikrId] ?? 0;

    if (current <= 0) return; // already completed

    final newCount = current - 1;
    final newMap = Map<String, int>.from(loaded.remainingCounts);
    newMap[dhikrId] = newCount;

    try {
      HapticFeedback.lightImpact();
    } catch (_) {}

    final willAllBeCompleted = loaded.items.every((d) {
      final rem = newMap[d.id] ?? d.count;
      return rem <= 0;
    });

    // Emit optimistically BEFORE async persistence so rapid taps never drop
    emit(loaded.copyWith(
      remainingCounts: newMap,
      justCompletedAll: willAllBeCompleted && !loaded.isAllCompleted,
    ));

    await _persistCategoryCounts(loaded.activeCategory, newMap);
  }

  Future<void> resetCategory() async {
    if (isClosed || state is! AdhkarLoaded) return;
    final loaded = state as AdhkarLoaded;
    final newMap = <String, int>{};

    for (final item in loaded.items) {
      newMap[item.id] = item.count;
    }

    emit(loaded.copyWith(remainingCounts: newMap));
    await _persistCategoryCounts(loaded.activeCategory, newMap);
  }

  void adjustFontScale(double delta) {
    if (isClosed || state is! AdhkarLoaded) return;
    final loaded = state as AdhkarLoaded;
    final newScale = (loaded.fontScale + delta).clamp(0.85, 1.40);
    emit(loaded.copyWith(fontScale: newScale));
  }
}
