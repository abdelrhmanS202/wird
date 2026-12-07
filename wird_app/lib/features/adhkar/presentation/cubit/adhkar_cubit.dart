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

  String _getTodayKey(String category, String dhikrId) {
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return 'adhkar_${dateStr}_${category}_$dhikrId';
  }

  Future<void> loadCategory(String category) async {
    debugPrint('🚀 [AdhkarCubit] بدء تحميل أذكار: $category');
    emit(AdhkarLoading());
    try {
      final items = await _dataSource.getAdhkarByCategory(category);
      final playlist = await _dataSource.getPlaylist(category);
      debugPrint('🎯 [AdhkarCubit] تم العثور على ${items.length} ذكراً لقسم: $category');

      final prefs = await SharedPreferences.getInstance();
      final remaining = <String, int>{};

      for (final item in items) {
        final savedRemaining = prefs.getInt(_getTodayKey(category, item.id));
        remaining[item.id] = savedRemaining ?? item.count;
      }

      emit(AdhkarLoaded(
        activeCategory: category,
        items: items,
        remainingCounts: remaining,
        playlistInfo: playlist,
      ));
      debugPrint('✅ [AdhkarCubit] انبعثت حالة AdhkarLoaded بنجاح لـ $category مع ${items.length} عنصر.');
    } catch (e, stack) {
      debugPrint('❌ [AdhkarCubit] خطأ أثناء تحميل $category: $e\n$stack');
      emit(AdhkarError('حدث خطأ أثناء تحميل الأذكار: $e'));
    }
  }

  Future<void> switchCategory(String newCategory) async {
    await loadCategory(newCategory);
  }

  Future<void> decrementDhikr(String dhikrId) async {
    if (state is! AdhkarLoaded) return;
    final loaded = state as AdhkarLoaded;
    final current = loaded.remainingCounts[dhikrId] ?? 0;

    if (current <= 0) return; // already completed

    final newCount = current - 1;
    final newMap = Map<String, int>.from(loaded.remainingCounts);
    newMap[dhikrId] = newCount;

    // Haptic feedback for tactile feel
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_getTodayKey(loaded.activeCategory, dhikrId), newCount);

    final willAllBeCompleted = loaded.items.every((d) {
      final rem = newMap[d.id] ?? d.count;
      return rem <= 0;
    });

    emit(loaded.copyWith(
      remainingCounts: newMap,
      justCompletedAll: willAllBeCompleted && !loaded.isAllCompleted,
    ));
  }

  Future<void> resetCategory() async {
    if (state is! AdhkarLoaded) return;
    final loaded = state as AdhkarLoaded;
    final prefs = await SharedPreferences.getInstance();
    final newMap = <String, int>{};

    for (final item in loaded.items) {
      newMap[item.id] = item.count;
      await prefs.remove(_getTodayKey(loaded.activeCategory, item.id));
    }

    emit(loaded.copyWith(remainingCounts: newMap));
  }

  void adjustFontScale(double delta) {
    if (state is! AdhkarLoaded) return;
    final loaded = state as AdhkarLoaded;
    final newScale = (loaded.fontScale + delta).clamp(0.85, 1.40);
    emit(loaded.copyWith(fontScale: newScale));
  }
}
