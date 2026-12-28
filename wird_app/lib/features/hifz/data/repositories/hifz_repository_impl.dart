import 'dart:math';
import 'package:dartz/dartz.dart';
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

  Future<void> _upsertPlanInLocalCaches(HifzPlanModel plan) async {
    await localDataSource.cacheCurrentPlan(plan);
    final existing = await localDataSource.getCachedPlans();
    final idx = existing.indexWhere((p) => p.id == plan.id);
    if (idx >= 0) {
      existing[idx] = plan;
    } else {
      existing.insert(0, plan);
    }
    await localDataSource.cachePlans(existing);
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
      await _upsertPlanInLocalCaches(plan);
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
      await _upsertPlanInLocalCaches(localPlan);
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
      await _upsertPlanInLocalCaches(plan);
      return Right(plan);
    } catch (e) {
      // Local update
      HifzPlanModel? target = await localDataSource.getCachedCurrentPlan();
      if (target == null || target.id != planId) {
        final plans = await localDataSource.getCachedPlans();
        final match = plans.where((p) => p.id == planId);
        target = match.isNotEmpty ? match.first : null;
      }
      if (target != null) {
        final current = target;
        final addRepeats = repetitionsCompleted ?? (sessionType == 'self_test' ? 0 : 1);
        final newDone = current.targetRepeats > 0
            ? (current.completedRepeats + addRepeats).clamp(0, current.targetRepeats)
            : (current.completedRepeats + addRepeats);
        final newMastery = testScore != null
            ? max(current.masteryScore, testScore)
            : current.masteryScore;
        final newStatus = (current.status == 'completed' || (testScore != null && testScore >= 85))
            ? 'completed'
            : (current.targetRepeats > 0 && newDone >= current.targetRepeats
                ? 'needs_review'
                : 'in_progress');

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
          masteryScore: newMastery,
          isActive: current.isActive,
          lastPracticedAt: DateTime.now(),
          nextReviewAt: DateTime.now().add(const Duration(days: 1)),
        );
        await _upsertPlanInLocalCaches(updated);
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
    } catch (_) {
      final plans = await localDataSource.getCachedPlans();
      final matches = plans.where((p) => p.id == planId);
      if (matches.isEmpty) {
        return const Left(CacheFailure('الخطة غير موجودة'));
      }
      final activated = HifzPlanModel.fromEntity(matches.first);
      await localDataSource.cacheCurrentPlan(activated);
      return Right(activated);
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePlan(int planId) async {
    try {
      await remoteDataSource.deletePlan(planId);
    } catch (_) {
      // Allow offline cache deletion even when server is unreachable
    }
    await localDataSource.deleteCachedPlan(planId);
    return const Right(unit);
  }
}
