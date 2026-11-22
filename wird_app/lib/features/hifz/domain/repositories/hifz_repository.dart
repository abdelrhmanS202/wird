import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/hifz_plan_entity.dart';

abstract class HifzRepository {
  Future<Either<Failure, HifzPlanEntity>> getCurrentPlan();
  Future<Either<Failure, List<HifzPlanEntity>>> getAllPlans();
  Future<Either<Failure, HifzPlanEntity>> createPlan({
    String? title,
    required int surahNumber,
    required String surahName,
    required int startAyah,
    required int endAyah,
    int? targetRepeats,
    String? selectedSheikhId,
    bool? echoPauseEnabled,
    int? echoPauseSeconds,
  });
  Future<Either<Failure, HifzPlanEntity>> recordSession({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  });
  Future<Either<Failure, HifzPlanEntity>> activatePlan(int planId);
  Future<Either<Failure, Unit>> deletePlan(int planId);
}
