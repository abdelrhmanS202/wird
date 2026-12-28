import 'package:flutter/material.dart';

class MushafBookmarkColor {
  final String key;
  final String arabicName;
  final Color color;

  const MushafBookmarkColor({
    required this.key,
    required this.arabicName,
    required this.color,
  });

  static const List<MushafBookmarkColor> palette = [
    MushafBookmarkColor(
      key: 'crimson',
      arabicName: 'ياقوتي',
      color: Color(0xFFB71C1C),
    ),
    MushafBookmarkColor(
      key: 'emerald',
      arabicName: 'زمردي',
      color: Color(0xFF0E6B47),
    ),
    MushafBookmarkColor(
      key: 'gold',
      arabicName: 'ذهبي',
      color: Color(0xFFC5961B),
    ),
    MushafBookmarkColor(
      key: 'navy',
      arabicName: 'كحلي',
      color: Color(0xFF1D4E89),
    ),
    MushafBookmarkColor(
      key: 'purple',
      arabicName: 'بنفسجي',
      color: Color(0xFF6A3D9A),
    ),
  ];

  static MushafBookmarkColor fromKey(String? key) {
    return palette.firstWhere(
      (c) => c.key == key,
      orElse: () => palette.first,
    );
  }
}

class MushafBookmark {
  final String id;
  final int pageNumber;
  final String surahName;
  final int juzNumber;
  final String label;
  final String colorKey;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const List<({String label, String colorKey})> presetLabels = [
    (label: 'علامة ورد', colorKey: 'emerald'),
    (label: 'علامة حفظ', colorKey: 'gold'),
    (label: 'علامة تلاوة', colorKey: 'crimson'),
    (label: 'مراجعة', colorKey: 'navy'),
    (label: 'تدبر', colorKey: 'purple'),
  ];

  const MushafBookmark({
    required this.id,
    required this.pageNumber,
    required this.surahName,
    required this.juzNumber,
    required this.label,
    this.colorKey = 'crimson',
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  Color get color => MushafBookmarkColor.fromKey(colorKey).color;

  MushafBookmark copyWith({
    String? id,
    int? pageNumber,
    String? surahName,
    int? juzNumber,
    String? label,
    String? colorKey,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MushafBookmark(
      id: id ?? this.id,
      pageNumber: pageNumber ?? this.pageNumber,
      surahName: surahName ?? this.surahName,
      juzNumber: juzNumber ?? this.juzNumber,
      label: label ?? this.label,
      colorKey: colorKey ?? this.colorKey,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'page_number': pageNumber,
      'surah_name': surahName,
      'juz_number': juzNumber,
      'label': label,
      'color_key': colorKey,
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MushafBookmark.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final page = ((json['page_number'] ?? json['pageNumber']) as num?)?.toInt() ?? 1;
    final juz = ((json['juz_number'] ?? json['juzNumber']) as num?)?.toInt() ?? 1;
    final createdRaw = (json['created_at'] ?? json['createdAt'])?.toString();
    final updatedRaw = (json['updated_at'] ?? json['updatedAt'])?.toString();
    final parsedCreated = createdRaw != null ? DateTime.tryParse(createdRaw) ?? now : now;
    final parsedUpdated = updatedRaw != null ? DateTime.tryParse(updatedRaw) ?? parsedCreated : parsedCreated;
    final rawLabel = (json['label'] ?? 'علامة تلاوة').toString().trim();

    return MushafBookmark(
      id: (json['id']?.toString().isNotEmpty == true)
          ? json['id'].toString()
          : 'bm_${page}_${parsedCreated.millisecondsSinceEpoch}',
      pageNumber: page.clamp(1, 604),
      surahName: (json['surah_name'] ?? json['surahName'] ?? '').toString(),
      juzNumber: juz.clamp(1, 30),
      label: rawLabel.isEmpty ? 'علامة تلاوة' : rawLabel,
      colorKey: (json['color_key'] ?? json['colorKey'] ?? 'crimson').toString(),
      note: json['note']?.toString().trim().isEmpty == true
          ? null
          : json['note']?.toString().trim(),
      createdAt: parsedCreated,
      updatedAt: parsedUpdated,
    );
  }
}
