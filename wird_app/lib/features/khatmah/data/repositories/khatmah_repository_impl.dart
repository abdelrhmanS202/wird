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
      offlineSyncService!.syncPendingData().catchError((_) => false);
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
    final remainingPages = (604 - startPage + 1).clamp(1, 604);
    final dailyPages = (remainingPages / targetDays).ceil().clamp(1, 604);
    final localModel = KhatmahModel(
      id: DateTime.now().millisecondsSinceEpoch,
      title: title?.trim().isNotEmpty == true ? title!.trim() : 'ختمة الـ $targetDays يوماً',
      targetDays: targetDays,
      startPage: startPage,
      currentPage: startPage,
      dailyTargetPages: dailyPages,
      startDate: DateTime.now(),
      expectedEndDate: DateTime.now().add(Duration(days: targetDays)),
      isCompleted: false,
      bonusPages: 0,
    );

    try {
      final remoteKhatmah = await remoteDataSource.createKhatmah(
        targetDays: targetDays,
        startPage: startPage,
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
    try {
      // Try remote first
      final remoteKhatmah = await remoteDataSource.logKhatmahProgress(
        fromPage: fromPage,
        toPage: toPage,
        notes: notes,
      );
      await localDataSource.cacheKhatmah(remoteKhatmah);
      return Right(remoteKhatmah);
    } catch (_) {
      // Offline mode: calculate progress and bonus locally and enqueue for sync!
      offlineSyncService?.enqueueKhatmahProgress(
        fromPage: fromPage,
        toPage: toPage,
        notes: notes,
      );
      try {
        final current = await localDataSource.getLastKhatmah();
        final actualPagesRead = (toPage - fromPage + 1);
        final bonus = actualPagesRead > current.dailyTargetPages
            ? actualPagesRead - current.dailyTargetPages
            : 0;
        final nextStartPage = (toPage + 1).clamp(1, 604);
        final isFinished = toPage >= 604;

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
