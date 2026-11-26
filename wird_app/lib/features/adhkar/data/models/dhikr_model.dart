import 'package:equatable/equatable.dart';

class DhikrItem extends Equatable {
  final String id;
  final String category; // 'sabah', 'masaa', 'both'
  final String title;
  final String text;
  final int count;
  final String fadl;
  final String source;
  final String explanation;

  const DhikrItem({
    required this.id,
    required this.category,
    required this.title,
    required this.text,
    required this.count,
    required this.fadl,
    required this.source,
    required this.explanation,
  });

  factory DhikrItem.fromJson(Map<String, dynamic> json) {
    return DhikrItem(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? 'both',
      title: json['title'] as String? ?? '',
      text: json['text'] as String? ?? '',
      count: json['count'] as int? ?? 1,
      fadl: json['fadl'] as String? ?? '',
      source: json['source'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'title': title,
    'text': text,
    'count': count,
    'fadl': fadl,
    'source': source,
    'explanation': explanation,
  };

  @override
  List<Object?> get props => [id, category, title, text, count, fadl, source, explanation];
}

class AdhkarPlaylistInfo extends Equatable {
  final String title;
  final String reciter;
  final String youtubeUrl;

  const AdhkarPlaylistInfo({
    required this.title,
    required this.reciter,
    required this.youtubeUrl,
  });

  factory AdhkarPlaylistInfo.fromJson(Map<String, dynamic> json) {
    return AdhkarPlaylistInfo(
      title: json['title'] as String? ?? '',
      reciter: json['reciter'] as String? ?? '',
      youtubeUrl: json['youtube_url'] as String? ?? '',
    );
  }

  @override
  List<Object?> get props => [title, reciter, youtubeUrl];
}
