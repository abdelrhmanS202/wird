import 'package:dartz/dartz.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../domain/entities/khatmah_entity.dart';
import '../../domain/repositories/khatmah_repository.dart';
import '../datasources/khatmah_local_data_source.dart';
import '../datasources/khatmah_remote_data_source.dart';
import '../models/khatmah_model.dart';

class KhatmahRepositoryImpl implements KhatmahRepository {
  final KhatmahRemoteDataSource remoteDataSource;
  final KhatmahLocalDataSource localDataSource;
  final OfflineSyncService? offlineSyncService;

  KhatmahRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    this.offlineSyncService,
  });

  @override
  Future<Either<Failure, KhatmahEntity>> getCurrentKhatmah() async {
    if (offlineSyncService != null && offlineSyncService!.hasPendingSync()) {
      try {
        await offlineSyncService!.syncPendingData();
      } catch (_) {}
    }
    try {
      final remoteKhatmah = await remoteDataSource.getCurrentKhatmah();
      await localDataSource.cacheKhatmah(remoteKhatmah);
      return Right(remoteKhatmah);
    } catch (_) {
      // Offline fallback: load from local cache
      try {
        final localKhatmah = await localDataSource.getLastKhatmah();
        return Right(localKhatmah);
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message ?? 'خطأ في استرجاع الختمة المحلية'));
      }
    }
  }

  @override
  Future<Either<Failure, List<KhatmahEntity>>> getAllKhatmahs() async {
    try {
      final remoteList = await remoteDataSource.getAllKhatmahs();
      await localDataSource.saveAllKhatmahs(remoteList);
      return Right(remoteList);
    } catch (_) {
      try {
        final localList = await localDataSource.getAllKhatmahs();
        return Right(localList);
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message ?? 'خطأ في استرجاع قائمة الختمات'));
      }
    }
  }

  @override
  Future<Either<Failure, KhatmahEntity>> createKhatmah({
    required int targetDays,
    required int startPage,
    String? title,
  }) async {
    final safeTargetDays = targetDays < 1 ? 1 : targetDays;
    final safeStartPage = startPage.clamp(1, 604);
    final remainingPages = (604 - safeStartPage + 1).clamp(1, 604);
    final dailyPages = (remainingPages / safeTargetDays).ceil().clamp(1, 604);
    final localModel = KhatmahModel(
      id: -((DateTime.now().millisecondsSinceEpoch % 1000000000) + 1),
      title: title?.trim().isNotEmpty == true ? title!.trim() : 'ختمة الـ $safeTargetDays يوماً',
      targetDays: safeTargetDays,
      startPage: safeStartPage,
      currentPage: safeStartPage,
      dailyTargetPages: dailyPages,
      startDate: DateTime.now(),
      expectedEndDate: DateTime.now().add(Duration(days: safeTargetDays)),
      isCompleted: false,
      isActive: true,
      bonusPages: 0,
    );

    try {
      final remoteKhatmah = await remoteDataSource.createKhatmah(
        targetDays: safeTargetDays,
        startPage: safeStartPage,
        title: title,
      );
      await localDataSource.cacheKhatmah(remoteKhatmah);
      return Right(remoteKhatmah);
    } catch (_) {
      // Offline mode: cache local model immediately
      await localDataSource.cacheKhatmah(localModel);
      return Right(localModel);
    }
  }

  @override
  Future<Either<Failure, KhatmahEntity>> setActiveKhatmah(int id) async {
    try {
      final remoteKhatmah = await remoteDataSource.setActiveKhatmah(id);
      await localDataSource.cacheKhatmah(remoteKhatmah);
      return Right(remoteKhatmah);
    } catch (_) {
      try {
        final localKhatmah = await localDataSource.setActiveKhatmah(id);
        return Right(localKhatmah);
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message ?? 'تعذر تنشيط الختمة'));
      }
    }
  }

  @override
  Future<Either<Failure, void>> deleteKhatmah(int id) async {
    try {
      await remoteDataSource.deleteKhatmah(id);
      await localDataSource.deleteKhatmah(id);
      return const Right(null);
    } catch (_) {
      try {
        await localDataSource.deleteKhatmah(id);
        return const Right(null);
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message ?? 'تعذر حذف الختمة'));
      }
    }
  }

  @override
  Future<Either<Failure, KhatmahEntity>> logKhatmahProgress({
    required int fromPage,
    required int toPage,
    String? notes,
  }) async {
    int? currentKhatmahId;
    try {
      currentKhatmahId = (await localDataSource.getLastKhatmah()).id;
    } catch (_) {}
    final now = DateTime.now();
    final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    try {
      // Try remote first
      final remoteKhatmah = await remoteDataSource.logKhatmahProgress(
        fromPage: fromPage,
        toPage: toPage,
        notes: notes,
        khatmahId: currentKhatmahId,
        logDate: todayStr,
      );
      await localDataSource.cacheKhatmah(remoteKhatmah);
      return Right(remoteKhatmah);
    } catch (_) {
      // Offline mode: calculate progress and bonus locally and enqueue for sync!
      await offlineSyncService?.enqueueKhatmahProgress(
        fromPage: fromPage,
        toPage: toPage,
        notes: notes,
        khatmahId: currentKhatmahId,
        logDate: todayStr,
      );
      try {
        final current = await localDataSource.getLastKhatmah();
        final actualPagesRead = (toPage - fromPage + 1).clamp(0, 604);
        final bonus = actualPagesRead > current.dailyTargetPages
            ? actualPagesRead - current.dailyTargetPages
            : 0;
        final nextStartPage = toPage < current.currentPage
            ? current.currentPage
            : (toPage + 1).clamp(1, 604);
        final isFinished = current.isCompleted || toPage >= 604;

        final updated = current.copyWith(
          currentPage: nextStartPage,
          isCompleted: isFinished,
          bonusPages: current.bonusPages + bonus,
        );

        await localDataSource.cacheKhatmah(updated);
        return Right(updated);
      } on CacheException catch (e) {
        return Left(CacheFailure(e.message ?? 'فشل في حفظ التقدم محلياً'));
      }
    }
  }
}
