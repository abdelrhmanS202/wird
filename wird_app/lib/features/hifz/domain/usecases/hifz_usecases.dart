import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/hifz_plan_entity.dart';
import '../repositories/hifz_repository.dart';

class GetCurrentHifzPlanUseCase {
  final HifzRepository repository;
  GetCurrentHifzPlanUseCase(this.repository);

  Future<Either<Failure, HifzPlanEntity>> call() =>
      repository.getCurrentPlan();
}

class GetAllHifzPlansUseCase {
  final HifzRepository repository;
  GetAllHifzPlansUseCase(this.repository);

  Future<Either<Failure, List<HifzPlanEntity>>> call() =>
      repository.getAllPlans();
}

class CreateHifzPlanUseCase {
  final HifzRepository repository;
  CreateHifzPlanUseCase(this.repository);

  Future<Either<Failure, HifzPlanEntity>> call({
    String? title,
    required int surahNumber,
    required String surahName,
    required int startAyah,
    required int endAyah,
    int? targetRepeats,
    String? selectedSheikhId,
    bool? echoPauseEnabled,
    int? echoPauseSeconds,
  }) =>
      repository.createPlan(
        title: title,
        surahNumber: surahNumber,
        surahName: surahName,
        startAyah: startAyah,
        endAyah: endAyah,
        targetRepeats: targetRepeats,
        selectedSheikhId: selectedSheikhId,
        echoPauseEnabled: echoPauseEnabled,
        echoPauseSeconds: echoPauseSeconds,
      );
}

class RecordHifzSessionUseCase {
  final HifzRepository repository;
  RecordHifzSessionUseCase(this.repository);

  Future<Either<Failure, HifzPlanEntity>> call({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  }) =>
      repository.recordSession(
        planId: planId,
        sessionType: sessionType,
        repetitionsCompleted: repetitionsCompleted,
        durationSeconds: durationSeconds,
        testScore: testScore,
      );
}

class ActivateHifzPlanUseCase {
  final HifzRepository repository;
  ActivateHifzPlanUseCase(this.repository);

  Future<Either<Failure, HifzPlanEntity>> call(int planId) =>
      repository.activatePlan(planId);
}

class DeleteHifzPlanUseCase {
  final HifzRepository repository;
  DeleteHifzPlanUseCase(this.repository);

  Future<Either<Failure, Unit>> call(int planId) =>
      repository.deletePlan(planId);
}
