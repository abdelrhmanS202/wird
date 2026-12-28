import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../datasources/quran_data_source.dart';
import '../models/mushaf_bookmark.dart';

/// Manages multiple Mushaf bookmarks cleanly separated from auto last-read page.
/// Supports both Guest mode (local persistent storage) and Authenticated users
/// (user-scoped local cache + backend sync + automatic guest bookmark merge on sign-in).
class MushafBookmarkService extends ChangeNotifier {
  static final MushafBookmarkService instance = MushafBookmarkService._internal();
  factory MushafBookmarkService() => instance;
  MushafBookmarkService._internal();

  static const String _guestStorageKey = 'mushaf_bookmarks_guest_v1';
  static String _userStorageKey(int userId) => 'mushaf_bookmarks_user_${userId}_v1';
  static String _deletedIdsStorageKey(int userId) =>
      userId <= 0 ? 'mushaf_bookmarks_deleted_guest_v1' : 'mushaf_bookmarks_deleted_user_${userId}_v1';

  int _activeUserId = 0; // 0 = guest
  bool _loaded = false;
  List<MushafBookmark> _bookmarks = [];
  Set<String> _deletedIds = {};

  int get activeUserId => _activeUserId;
  bool get isGuest => _activeUserId <= 0;
  bool get isLoaded => _loaded;
  List<MushafBookmark> get bookmarks => List.unmodifiable(_bookmarks);

  List<MushafBookmark> bookmarksForPage(int pageNumber) {
    return _bookmarks.where((b) => b.pageNumber == pageNumber).toList();
  }

  bool hasBookmarkOnPage(int pageNumber) {
    return _bookmarks.any((b) => b.pageNumber == pageNumber);
  }

  /// Loads bookmarks scoped to [userId] (0 for guest).
  /// Migrates legacy single bookmark if present, and merges guest bookmarks on login.
  Future<void> loadForUser({
    required int userId,
    int? legacyBookmarkPage,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final safeUserId = userId < 0 ? 0 : userId;
    final storageKey = safeUserId == 0 ? _guestStorageKey : _userStorageKey(safeUserId);

    List<MushafBookmark> loaded = _decodeList(prefs.getString(storageKey));
    final deletedIds = (prefs.getStringList(_deletedIdsStorageKey(safeUserId)) ?? const <String>[]).toSet();

    // If logging in as a real user, merge any locally created guest bookmarks seamlessly
    // then clear _guestStorageKey so guest bookmarks never leak into subsequent accounts.
    if (safeUserId > 0) {
      final guestItems = _decodeList(prefs.getString(_guestStorageKey));
      if (guestItems.isNotEmpty) {
        bool mergedAny = false;
        for (final g in guestItems) {
          if (deletedIds.contains(g.id)) continue;
          final exists = loaded.any(
            (b) => b.id == g.id || (b.pageNumber == g.pageNumber && b.label == g.label),
          );
          if (!exists) {
            loaded.add(g);
            mergedAny = true;
          }
        }
        if (mergedAny) {
          loaded.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          await prefs.setString(storageKey, _encodeList(loaded));
        }
        await prefs.remove(_guestStorageKey);
      }
    }

    // One-time migration from legacy single bookmark page if list is empty
    if (loaded.isEmpty &&
        legacyBookmarkPage != null &&
        legacyBookmarkPage >= 1 &&
        legacyBookmarkPage <= 604) {
      final legacyId = 'bm_legacy_$legacyBookmarkPage';
      if (!deletedIds.contains(legacyId)) {
        final surah = QuranDataSource.getSurahForPage(legacyBookmarkPage);
        final juz = QuranDataSource.getJuzForPage(legacyBookmarkPage);
        final now = DateTime.now();
        loaded = [
          MushafBookmark(
            id: legacyId,
            pageNumber: legacyBookmarkPage,
            surahName: surah.name,
            juzNumber: juz,
            label: 'علامة تلاوة',
            colorKey: 'crimson',
            createdAt: now,
            updatedAt: now,
          ),
        ];
        await prefs.setString(storageKey, _encodeList(loaded));
      }
    }

    loaded.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _activeUserId = safeUserId;
    _bookmarks = loaded;
    _deletedIds = deletedIds;
    _loaded = true;
    notifyListeners();
  }

  Future<MushafBookmark> addBookmark({
    required int pageNumber,
    required String label,
    String colorKey = 'crimson',
    String? note,
    int? userId,
  }) async {
    if (userId != null && (userId != _activeUserId || !_loaded)) {
      await loadForUser(userId: userId);
    }

    final clampedPage = pageNumber.clamp(1, 604);
    final surah = QuranDataSource.getSurahForPage(clampedPage);
    final juz = QuranDataSource.getJuzForPage(clampedPage);
    final now = DateTime.now();
    final cleanLabel = label.trim().isEmpty ? 'علامة تلاوة' : label.trim();

    final bookmark = MushafBookmark(
      id: 'bm_${clampedPage}_${now.microsecondsSinceEpoch}',
      pageNumber: clampedPage,
      surahName: surah.name,
      juzNumber: juz,
      label: cleanLabel,
      colorKey: colorKey,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      createdAt: now,
      updatedAt: now,
    );

    _bookmarks = [bookmark, ..._bookmarks];
    await _persistActive();
    notifyListeners();
    return bookmark;
  }

  Future<void> updateBookmark(MushafBookmark updated) async {
    final idx = _bookmarks.indexWhere((b) => b.id == updated.id);
    if (idx < 0) return;

    final clampedPage = updated.pageNumber.clamp(1, 604);
    final surah = QuranDataSource.getSurahForPage(clampedPage);
    final juz = QuranDataSource.getJuzForPage(clampedPage);

    final next = updated.copyWith(
      pageNumber: clampedPage,
      surahName: updated.surahName.isEmpty ? surah.name : updated.surahName,
      juzNumber: juz,
      updatedAt: DateTime.now(),
    );

    final copy = List<MushafBookmark>.from(_bookmarks);
    copy[idx] = next;
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _bookmarks = copy;
    await _persistActive();
    notifyListeners();
  }

  Future<MushafBookmark?> deleteBookmark(String id) async {
    final idx = _bookmarks.indexWhere((b) => b.id == id);
    if (idx < 0) return null;

    final removed = _bookmarks[idx];
    final copy = List<MushafBookmark>.from(_bookmarks)..removeAt(idx);
    _bookmarks = copy;
    _deletedIds.add(id);
    await _persistActive();
    await _persistDeletedIds();
    notifyListeners();
    return removed;
  }

  Future<void> restoreBookmark(MushafBookmark bookmark) async {
    if (_bookmarks.any((b) => b.id == bookmark.id)) return;
    _deletedIds.remove(bookmark.id);
    _bookmarks = [bookmark, ..._bookmarks]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _persistActive();
    await _persistDeletedIds();
    notifyListeners();
  }

  /// Merges remote bookmarks returned by the Laravel backend into the active user's local cache.
  Future<void> applyFromBackendList(
    List<dynamic> rawList, {
    required int userId,
  }) async {
    if (userId <= 0) return;
    if (_activeUserId != userId || !_loaded) {
      await loadForUser(userId: userId);
    }

    final remoteItems = <MushafBookmark>[];
    for (final item in rawList) {
      if (item is Map) {
        try {
          remoteItems.add(MushafBookmark.fromJson(Map<String, dynamic>.from(item)));
        } catch (_) {}
      }
    }

    if (remoteItems.isEmpty && _bookmarks.isNotEmpty) {
      // Preserve local bookmarks if server has none yet (e.g. first sync)
      return;
    }

    final mergedById = <String, MushafBookmark>{};
    for (final local in _bookmarks) {
      mergedById[local.id] = local;
    }
    for (final remote in remoteItems) {
      if (_deletedIds.contains(remote.id)) continue;
      final existing = mergedById[remote.id];
      if (existing == null || !remote.updatedAt.isBefore(existing.updatedAt)) {
        mergedById[remote.id] = remote;
      }
    }

    _bookmarks = mergedById.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await _persistActive();
    notifyListeners();
  }

  List<Map<String, dynamic>> exportAsJsonList() {
    return _bookmarks.map((b) => b.toJson()).toList();
  }

  Future<void> _persistActive() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _activeUserId <= 0 ? _guestStorageKey : _userStorageKey(_activeUserId);
    await prefs.setString(key, _encodeList(_bookmarks));
  }

  Future<void> _persistDeletedIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_deletedIdsStorageKey(_activeUserId), _deletedIds.toList());
  }

  List<MushafBookmark> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => MushafBookmark.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  String _encodeList(List<MushafBookmark> items) {
    return jsonEncode(items.map((e) => e.toJson()).toList());
  }
}
