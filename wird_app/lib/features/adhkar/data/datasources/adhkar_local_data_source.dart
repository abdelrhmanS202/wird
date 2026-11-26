import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/dhikr_model.dart';

class AdhkarLocalDataSource {
  static final AdhkarLocalDataSource instance = AdhkarLocalDataSource._internal();
  factory AdhkarLocalDataSource() => instance;
  AdhkarLocalDataSource._internal();

  List<DhikrItem>? _cachedAdhkar;
  Map<String, AdhkarPlaylistInfo>? _cachedPlaylists;

  Future<void> init() async {
    if (_cachedAdhkar != null) return;
    try {
      final jsonStr = await rootBundle.loadString('assets/data/adhkar.json');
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
    } catch (e) {
      _cachedAdhkar = [];
      _cachedPlaylists = {};
    }
  }

  Future<List<DhikrItem>> getSabahAdhkar() async {
    await init();
    return _cachedAdhkar!
        .where((d) => d.category == 'sabah' || d.category == 'both')
        .toList();
  }

  Future<List<DhikrItem>> getMasaaAdhkar() async {
    await init();
    return _cachedAdhkar!
        .where((d) => d.category == 'masaa' || d.category == 'both')
        .toList();
  }

  Future<AdhkarPlaylistInfo?> getPlaylist(String category) async {
    await init();
    return _cachedPlaylists?[category];
  }
}
