import 'package:equatable/equatable.dart';
import '../../data/models/dhikr_model.dart';

abstract class AdhkarState extends Equatable {
  const AdhkarState();

  @override
  List<Object?> get props => [];
}

class AdhkarLoading extends AdhkarState {}

class AdhkarLoaded extends AdhkarState {
  final String activeCategory; // 'sabah' or 'masaa'
  final List<DhikrItem> items;
  final Map<String, int> remainingCounts;
  final double fontScale;
  final AdhkarPlaylistInfo? playlistInfo;
  final bool justCompletedAll;

  const AdhkarLoaded({
    required this.activeCategory,
    required this.items,
    required this.remainingCounts,
    this.fontScale = 1.0,
    this.playlistInfo,
    this.justCompletedAll = false,
  });

  int get totalItems => items.length;
  int get completedItems => items.where((d) => (remainingCounts[d.id] ?? d.count) <= 0).length;
  double get progressPercentage => totalItems > 0 ? (completedItems / totalItems) : 0.0;
  bool get isAllCompleted => totalItems > 0 && completedItems == totalItems;

  AdhkarLoaded copyWith({
    String? activeCategory,
    List<DhikrItem>? items,
    Map<String, int>? remainingCounts,
    double? fontScale,
    AdhkarPlaylistInfo? playlistInfo,
    bool? justCompletedAll,
  }) {
    return AdhkarLoaded(
      activeCategory: activeCategory ?? this.activeCategory,
      items: items ?? this.items,
      remainingCounts: remainingCounts ?? this.remainingCounts,
      fontScale: fontScale ?? this.fontScale,
      playlistInfo: playlistInfo ?? this.playlistInfo,
      justCompletedAll: justCompletedAll ?? false,
    );
  }

  @override
  List<Object?> get props => [
        activeCategory,
        items,
        remainingCounts,
        fontScale,
        playlistInfo,
        justCompletedAll,
      ];
}

class AdhkarError extends AdhkarState {
  final String message;
  const AdhkarError(this.message);

  @override
  List<Object?> get props => [message];
}
