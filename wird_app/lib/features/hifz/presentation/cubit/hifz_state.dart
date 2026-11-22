import 'package:equatable/equatable.dart';
import '../../domain/entities/hifz_plan_entity.dart';

abstract class HifzState extends Equatable {
  const HifzState();

  @override
  List<Object?> get props => [];
}

class HifzInitial extends HifzState {}

class HifzLoading extends HifzState {}

class HifzLoaded extends HifzState {
  final HifzPlanEntity activePlan;
  final List<HifzPlanEntity> allPlans;
  final bool justCelebratedCompletion;

  const HifzLoaded({
    required this.activePlan,
    required this.allPlans,
    this.justCelebratedCompletion = false,
  });

  HifzLoaded copyWith({
    HifzPlanEntity? activePlan,
    List<HifzPlanEntity>? allPlans,
    bool? justCelebratedCompletion,
  }) {
    return HifzLoaded(
      activePlan: activePlan ?? this.activePlan,
      allPlans: allPlans ?? this.allPlans,
      justCelebratedCompletion:
          justCelebratedCompletion ?? this.justCelebratedCompletion,
    );
  }

  @override
  List<Object?> get props => [activePlan, allPlans, justCelebratedCompletion];
}

class HifzError extends HifzState {
  final String message;

  const HifzError(this.message);

  @override
  List<Object?> get props => [message];
}
