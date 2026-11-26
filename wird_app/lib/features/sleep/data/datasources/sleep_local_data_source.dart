import 'dart:convert';
import 'package:flutter/services.dart';

class SleepDhikrItem {
  final String id;
  final String title;
  final String text;
  final int count;
  final String fadl;
  final String source;

  const SleepDhikrItem({
    required this.id,
    required this.title,
    required this.text,
    required this.count,
    required this.fadl,
    required this.source,
  });

  factory SleepDhikrItem.fromJson(Map<String, dynamic> json) {
    return SleepDhikrItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      text: json['text'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 1,
      fadl: json['fadl'] as String? ?? '',
      source: json['source'] as String? ?? '',
    );
  }
}

class NightSurah {
  final String title;
  final String hadithVirtue;
  final String audioUrl;

  const NightSurah({
    required this.title,
    required this.hadithVirtue,
    required this.audioUrl,
  });

  factory NightSurah.fromJson(Map<String, dynamic> json) {
    return NightSurah(
      title: json['title'] as String? ?? '',
      hadithVirtue: json['hadith_virtue'] as String? ?? '',
      audioUrl: json['audio_url'] as String? ?? '',
    );
  }
}

class SleepLocalDataSource {
  SleepLocalDataSource._();
  static final SleepLocalDataSource instance = SleepLocalDataSource._();

  List<SleepDhikrItem>? _cachedAdhkar;
  NightSurah? _cachedSurah;

  Future<void> _loadIfNeeded() async {
    if (_cachedAdhkar != null && _cachedSurah != null) return;
    try {
      final jsonStr = await rootBundle.loadString('assets/data/sleep_dhikr.json');
      final Map<String, dynamic> data = json.decode(jsonStr) as Map<String, dynamic>;

      if (data['night_surah'] != null) {
        _cachedSurah = NightSurah.fromJson(data['night_surah'] as Map<String, dynamic>);
      }

      final list = (data['adhkar'] as List<dynamic>? ?? [])
          .map((item) => SleepDhikrItem.fromJson(item as Map<String, dynamic>))
          .toList();
      _cachedAdhkar = list;
    } catch (_) {
      _cachedAdhkar = [];
    }
  }

  Future<List<SleepDhikrItem>> getSleepAdhkar() async {
    await _loadIfNeeded();
    return _cachedAdhkar ?? [];
  }

  Future<NightSurah?> getNightSurah() async {
    await _loadIfNeeded();
    return _cachedSurah;
  }
}
