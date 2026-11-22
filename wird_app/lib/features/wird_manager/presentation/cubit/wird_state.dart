import 'package:equatable/equatable.dart';
import '../../domain/entities/wird_entity.dart';

abstract class WirdState extends Equatable {
  const WirdState();
  @override
  List<Object?> get props => [];
}

class WirdInitial extends WirdState {}

class WirdLoading extends WirdState {}

class WirdLoaded extends WirdState {
  final List<WirdEntity> wirds;
  const WirdLoaded(this.wirds);
  @override
  List<Object?> get props => [wirds];
}

class WirdError extends WirdState {
  final String message;
  const WirdError(this.message);
  @override
  List<Object?> get props => [message];
}
