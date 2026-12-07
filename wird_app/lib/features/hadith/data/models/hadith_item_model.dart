import 'package:equatable/equatable.dart';

class HadithItemModel extends Equatable {
  final String id;
  final int number;
  final String chapter;
  final String narrator;
  final String text;
  final String takhrij;
  final String explanation;
  final String? topic;
  final String? book;

  const HadithItemModel({
    required this.id,
    required this.number,
    required this.chapter,
    required this.narrator,
    required this.text,
    required this.takhrij,
    required this.explanation,
    this.topic,
    this.book,
  });

  factory HadithItemModel.fromJson(Map<String, dynamic> json) {
    return HadithItemModel(
      id: json['id'] as String? ?? '',
      number: json['number'] as int? ?? 1,
      chapter: json['chapter'] as String? ?? '',
      narrator: json['narrator'] as String? ?? '',
      text: json['text'] as String? ?? '',
      takhrij: json['takhrij'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
      topic: json['topic'] as String?,
      book: json['book'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, number, chapter, narrator, text, takhrij, explanation, topic, book];
}
