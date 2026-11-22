import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/wird_entity.dart';
import '../../domain/repositories/wird_repository.dart';
import '../datasources/wird_local_data_source.dart';
import '../datasources/wird_remote_data_source.dart';
import '../models/wird_model.dart';

class WirdRepositoryImpl implements WirdRepository {
  final WirdRemoteDataSource remoteDataSource;
  final WirdLocalDataSource localDataSource;

  WirdRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<WirdEntity>>> getWirds() async {
    final localList = await localDataSource.getCachedWirds();

    // Background sync with backend without blocking UI
    remoteDataSource.getWirds().then((remoteList) async {
      if (remoteList.isNotEmpty) {
        await localDataSource.cacheWirds(remoteList);
      }
    }).catchError((_) {});

    return Right(localList);
  }

  @override
  Future<Either<Failure, WirdEntity>> createWird(Map<String, dynamic> data) async {
    final generatedId = data['id'] as int? ?? DateTime.now().millisecondsSinceEpoch;
    final mapWithId = Map<String, dynamic>.from(data);
    mapWithId['id'] = generatedId;
    final localWird = WirdModel.fromJson(mapWithId);

    // Save locally first for instant response
    final currentCached = await localDataSource.getCachedWirds();
    await localDataSource.cacheWirds([localWird, ...currentCached]);

    // Fire-and-forget background sync to backend
    remoteDataSource.createWird(mapWithId).then((remoteWird) async {
      final latest = await localDataSource.getCachedWirds();
      final replaced = latest.map((w) => w.id == generatedId ? remoteWird : w).toList();
      await localDataSource.cacheWirds(replaced);
    }).catchError((_) {});

    return Right(localWird);
  }

  @override
  Future<Either<Failure, WirdEntity>> updateWird(int wirdId, Map<String, dynamic> data) async {
    // 1. Immediately update local cache
    final currentCached = await localDataSource.getCachedWirds();
    WirdModel? updated;
    final updatedList = currentCached.map((w) {
      if (w.id == wirdId) {
        updated = w.copyWith(
          title: data['title'] as String?,
          type: data['type'] as String?,
          scheduleType: data['schedule_type'] as String?,
          fixedTime: data['fixed_time'] as String?,
          prayerName: data['prayer_name'] as String?,
          offsetMinutes: data['offset_minutes'] as int?,
          preAlarmMinutes: data['pre_alarm_minutes'] as int?,
          targetUnits: data['target_units'] as int?,
          unitLabel: data['unit_label'] as String?,
          frequency: data['frequency'] as String?,
          selectedDays: data['selected_days'] != null
              ? (data['selected_days'] as List)
                  .map((e) => int.tryParse(e.toString()) ?? 0)
                  .toList()
              : null,
          durationPlan: data['duration_plan'] as String?,
          mediaLink: data['media_link'] as String?,
          currentPage: data['current_page'] as int?,
        );
        return updated!;
      }
      return w;
    }).toList();

    if (updated != null) {
      await localDataSource.cacheWirds(updatedList);

      // 2. Fire-and-forget sync to backend
      remoteDataSource.updateWird(wirdId, data).then((remoteWird) async {
        final latest = await localDataSource.getCachedWirds();
        final replaced = latest.map((w) => w.id == wirdId ? remoteWird : w).toList();
        await localDataSource.cacheWirds(replaced);
      }).catchError((_) {});

      return Right(updated!);
    }

    return const Left(CacheFailure('فشل في العثور على الورد لتعديله'));
  }

  @override
  Future<Either<Failure, bool>> toggleComplete(int wirdId) async {
    final now = DateTime.now();
    final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    try {
      final result = await remoteDataSource.toggleComplete(wirdId);
      final current = await localDataSource.getCachedWirds();
      final updated = current.map((w) {
        if (w.id == wirdId) {
          return w.copyWith(
            lastCompletedDate: result ? todayStr : null,
            todayCompletedFromPage: result ? w.todayStartPage : null,
            todayCompletedToPage: result ? w.todayEndPage : null,
          );
        }
        return w;
      }).toList();
      await localDataSource.cacheWirds(updated);
      return Right(result);
    } catch (_) {
      final current = await localDataSource.getCachedWirds();
      bool newStatus = true;
      final updated = current.map((w) {
        if (w.id == wirdId) {
          newStatus = !w.isCompletedToday;
          return w.copyWith(
            lastCompletedDate: newStatus ? todayStr : null,
            todayCompletedFromPage: newStatus ? w.todayStartPage : null,
            todayCompletedToPage: newStatus ? w.todayEndPage : null,
          );
        }
        return w;
      }).toList();
      await localDataSource.cacheWirds(updated);
      return Right(newStatus);
    }
  }

  @override
  Future<Either<Failure, WirdEntity>> logProgress({
    required int wirdId,
    required int fromPage,
    required int toPage,
    String readingMode = 'in_app',
    String? notes,
  }) async {
    final nextPage = (toPage + 1).clamp(1, 604);
    final now = DateTime.now();
    final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    try {
      await remoteDataSource.logProgress(wirdId, {
        'from_page': fromPage,
        'to_page': toPage,
        'reading_mode': readingMode,
        'notes': notes,
      });
    } catch (_) {}

    // Update local cache
    final current = await localDataSource.getCachedWirds();
    WirdModel? updatedWird;
    final updatedList = current.map((w) {
      if (w.id == wirdId) {
        final startPage = w.isCompletedToday ? (w.todayCompletedFromPage ?? fromPage) : fromPage;
        updatedWird = w.copyWith(
          currentPage: nextPage,
          todayCompletedFromPage: startPage,
          todayCompletedToPage: toPage,
          lastCompletedDate: todayStr,
          pendingPhysicalPledge: false,
        );
        return updatedWird!;
      }
      return w;
    }).toList();

    await localDataSource.cacheWirds(updatedList);
    if (updatedWird != null) {
      return Right(updatedWird!);
    }
    return const Left(CacheFailure('تعذر تحديث الورد'));
  }

  @override
  Future<Either<Failure, void>> setPendingPledge({
    required int wirdId,
    required bool pending,
  }) async {
    try {
      await remoteDataSource.setPendingPledge(wirdId, pending);
    } catch (_) {}

    final current = await localDataSource.getCachedWirds();
    final updatedList = current.map((w) {
      if (w.id == wirdId) {
        return w.copyWith(pendingPhysicalPledge: pending);
      }
      return w;
    }).toList();

    await localDataSource.cacheWirds(updatedList);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteWird(int wirdId) async {
    final current = await localDataSource.getCachedWirds();
    final updated = current.where((w) => w.id != wirdId).toList();
    await localDataSource.cacheWirds(updated);

    remoteDataSource.deleteWird(wirdId).catchError((_) {});
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> clearAllWirds() async {
    await localDataSource.cacheWirds([]);
    return const Right(null);
  }
}
