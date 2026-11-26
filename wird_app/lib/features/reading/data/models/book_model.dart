class BookModel {
  final String id;
  final String title;
  final String author;
  final String category;
  final int totalPages;
  final String description;

  const BookModel({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.totalPages,
    required this.description,
  });

  factory BookModel.fromJson(Map<String, dynamic> json) {
    return BookModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      category: json['category'] as String? ?? 'عام',
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 200,
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'category': category,
      'totalPages': totalPages,
      'description': description,
    };
  }
}
