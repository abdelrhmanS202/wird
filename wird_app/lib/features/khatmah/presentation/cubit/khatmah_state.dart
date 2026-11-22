import 'package:equatable/equatable.dart';
import '../../domain/entities/khatmah_entity.dart';

abstract class KhatmahState extends Equatable {
  const KhatmahState();

  @override
  List<Object?> get props => [];
}

class KhatmahInitial extends KhatmahState {}

class KhatmahLoading extends KhatmahState {}

class KhatmahLoaded extends KhatmahState {
  final KhatmahEntity khatmah;
  final List<KhatmahEntity> allKhatmahs;
  final bool justCelebratedBonus;
  final int bonusAmount;

  const KhatmahLoaded({
    required this.khatmah,
    this.allKhatmahs = const [],
    this.justCelebratedBonus = false,
    this.bonusAmount = 0,
  });

  @override
  List<Object?> get props => [khatmah, allKhatmahs, justCelebratedBonus, bonusAmount];
}

class KhatmahError extends KhatmahState {
  final String message;

  const KhatmahError(this.message);

  @override
  List<Object?> get props => [message];
}
