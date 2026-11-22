import 'package:dartz/dartz.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/hifz_plan_entity.dart';
import '../../domain/repositories/hifz_repository.dart';
import '../datasources/hifz_local_data_source.dart';
import '../datasources/hifz_remote_data_source.dart';
import '../models/hifz_plan_model.dart';

class HifzRepositoryImpl implements HifzRepository {
  final HifzRemoteDataSource remoteDataSource;
  final HifzLocalDataSource localDataSource;

  HifzRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, HifzPlanEntity>> getCurrentPlan() async {
    try {
      final remotePlan = await remoteDataSource.getCurrentPlan();
      await localDataSource.cacheCurrentPlan(remotePlan);
      return Right(remotePlan);
    } catch (_) {
      final cached = await localDataSource.getCachedCurrentPlan();
      if (cached != null) {
        return Right(cached);
      }
      // Offline fallback initial default plan
      const fallback = HifzPlanModel(
        id: 1,
        title: 'حفظ سورة الفاتحة',
        surahNumber: 1,
        surahName: 'الفاتحة',
        startAyah: 1,
        endAyah: 7,
        totalAyahs: 7,
        targetRepeats: 5,
        completedRepeats: 0,
        progressPercentage: 0.0,
        selectedSheikhId: 'minshawy',
        echoPauseEnabled: true,
        echoPauseSeconds: 3,
        status: 'in_progress',
        masteryScore: 0,
        isActive: true,
      );
      await localDataSource.cacheCurrentPlan(fallback);
      return const Right(fallback);
    }
  }

  @override
  Future<Either<Failure, List<HifzPlanEntity>>> getAllPlans() async {
    try {
      final remotePlans = await remoteDataSource.getAllPlans();
      await localDataSource.cachePlans(remotePlans);
      return Right(remotePlans);
    } catch (_) {
      final cached = await localDataSource.getCachedPlans();
      if (cached.isNotEmpty) {
        return Right(cached);
      }
      final current = await localDataSource.getCachedCurrentPlan();
      if (current != null) {
        return Right([current]);
      }
      return const Right([]);
    }
  }

  @override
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
  }) async {
    try {
      final plan = await remoteDataSource.createPlan(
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
      await localDataSource.cacheCurrentPlan(plan);
      return Right(plan);
    } catch (e) {
      // Local fallback creation for offline mode
      final localPlan = HifzPlanModel(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title ?? 'حفظ $surahName ($startAyah-$endAyah)',
        surahNumber: surahNumber,
        surahName: surahName,
        startAyah: startAyah,
        endAyah: endAyah,
        totalAyahs: endAyah - startAyah + 1,
        targetRepeats: targetRepeats ?? 5,
        completedRepeats: 0,
        progressPercentage: 0.0,
        selectedSheikhId: selectedSheikhId ?? 'minshawy',
        echoPauseEnabled: echoPauseEnabled ?? true,
        echoPauseSeconds: echoPauseSeconds ?? 3,
        status: 'in_progress',
        masteryScore: 0,
        isActive: true,
      );
      await localDataSource.cacheCurrentPlan(localPlan);
      return Right(localPlan);
    }
  }

  @override
  Future<Either<Failure, HifzPlanEntity>> recordSession({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  }) async {
    try {
      final plan = await remoteDataSource.recordSession(
        planId: planId,
        sessionType: sessionType,
        repetitionsCompleted: repetitionsCompleted,
        durationSeconds: durationSeconds,
        testScore: testScore,
      );
      await localDataSource.cacheCurrentPlan(plan);
      return Right(plan);
    } catch (e) {
      // Local update
      final current = await localDataSource.getCachedCurrentPlan();
      if (current != null && current.id == planId) {
        final addRepeats = repetitionsCompleted ?? 1;
        final newDone = (current.completedRepeats + addRepeats)
            .clamp(0, current.targetRepeats);
        final newStatus = (testScore != null && testScore >= 85)
            ? 'completed'
            : (newDone >= current.targetRepeats ? 'needs_review' : 'in_progress');

        final updated = HifzPlanModel(
          id: current.id,
          title: current.title,
          surahNumber: current.surahNumber,
          surahName: current.surahName,
          startAyah: current.startAyah,
          endAyah: current.endAyah,
          totalAyahs: current.totalAyahs,
          targetRepeats: current.targetRepeats,
          completedRepeats: newDone,
          progressPercentage:
              current.targetRepeats > 0 ? newDone / current.targetRepeats : 1.0,
          selectedSheikhId: current.selectedSheikhId,
          echoPauseEnabled: current.echoPauseEnabled,
          echoPauseSeconds: current.echoPauseSeconds,
          status: newStatus,
          masteryScore: testScore ?? current.masteryScore,
          isActive: current.isActive,
          lastPracticedAt: DateTime.now(),
          nextReviewAt: DateTime.now().add(const Duration(days: 1)),
        );
        await localDataSource.cacheCurrentPlan(updated);
        return Right(updated);
      }
      return const Left(ServerFailure('تعذر تسجيل الجلسة'));
    }
  }

  @override
  Future<Either<Failure, HifzPlanEntity>> activatePlan(int planId) async {
    try {
      final plan = await remoteDataSource.activatePlan(planId);
      await localDataSource.cacheCurrentPlan(plan);
      return Right(plan);
    } catch (e) {
      final plans = await localDataSource.getCachedPlans();
      final match = plans.firstWhere(
        (p) => p.id == planId,
        orElse: () => throw const ServerException('الخطة غير موجودة'),
      );
      final activated = HifzPlanModel.fromEntity(match);
      await localDataSource.cacheCurrentPlan(activated);
      return Right(activated);
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePlan(int planId) async {
    try {
      await remoteDataSource.deletePlan(planId);
      return const Right(unit);
    } catch (e) {
      return const Right(unit);
    }
  }
}
