import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../domain/entities/wird_entity.dart';
import '../../domain/repositories/wird_repository.dart';
import '../datasources/wird_local_data_source.dart';
import '../datasources/wird_remote_data_source.dart';
import '../models/wird_model.dart';

class WirdRepositoryImpl implements WirdRepository {
  final WirdRemoteDataSource remoteDataSource;
  final WirdLocalDataSource localDataSource;
  final OfflineSyncService? offlineSyncService;

  WirdRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    this.offlineSyncService,
  });

  List<WirdModel> _deduplicateModels(List<WirdModel> list) {
    final seenIds = <int>{};
    final seenKeys = <String>{};
    final result = <WirdModel>[];
    for (final w in list) {
      final type = w.type.toLowerCase().trim();
      final title = w.title.toLowerCase().trim();
      final key = '$type:$title';
      if (w.id > 0 && seenIds.contains(w.id)) continue;
      if (seenKeys.contains(key)) continue;
      if (w.id > 0) seenIds.add(w.id);
      seenKeys.add(key);
      result.add(w);
    }
    return result;
  }

  @override
  Future<Either<Failure, List<WirdEntity>>> getWirds() async {
    // 1. Sync any pending offline/widget changes if available
    try {
      if (offlineSyncService != null) {
        await offlineSyncService!.syncPendingData();
      }
    } catch (_) {}

    // 2. Fetch fresh truth from remote server
    try {
      final remoteList = await remoteDataSource.getWirds();
      final cleanList = _deduplicateModels(remoteList);
      await localDataSource.cacheWirds(cleanList);
      return Right(cleanList);
    } catch (_) {
      // 3. Fallback to local cache if network is down or offline
      final localList = await localDataSource.getCachedWirds();
      return Right(_deduplicateModels(localList));
    }
  }

  @override
  Future<Either<Failure, WirdEntity>> createWird(Map<String, dynamic> data) async {
    // Use a 32-bit negative temporary ID so Android PendingIntent / notification IDs never overflow
    final generatedId = data['id'] as int? ?? -((DateTime.now().millisecondsSinceEpoch % 1000000000) + 1);
    final mapWithId = Map<String, dynamic>.from(data);
    mapWithId['id'] = generatedId;
    final localWird = WirdModel.fromJson(mapWithId);
    final currentCached = await localDataSource.getCachedWirds();

    // Try remote first so we get the real database ID (prevents 404 on immediate edit/delete)
    try {
      final remoteWird = await remoteDataSource.createWird(mapWithId);
      final updatedList = _deduplicateModels([
        remoteWird,
        ...currentCached.where((w) =>
            w.id != generatedId &&
            w.id != remoteWird.id &&
            !(w.type.toLowerCase().trim() == remoteWird.type.toLowerCase().trim() &&
                w.title.toLowerCase().trim() == remoteWird.title.toLowerCase().trim())),
      ]);
      await localDataSource.cacheWirds(updatedList);
      return Right(remoteWird);
    } catch (_) {
      // Offline fallback: cache locally and enqueue for sync
      final updatedList = _deduplicateModels([
        localWird,
        ...currentCached.where((w) =>
            w.id != generatedId &&
            !(w.type.toLowerCase().trim() == localWird.type.toLowerCase().trim() &&
                w.title.toLowerCase().trim() == localWird.title.toLowerCase().trim())),
      ]);
      await localDataSource.cacheWirds(updatedList);
      final queuePayload = Map<String, dynamic>.from(mapWithId);
      queuePayload['client_id'] = generatedId.toString();
      await offlineSyncService?.enqueueCreatedWird(queuePayload);
      return Right(localWird);
    }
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
          sleepGuardMode: data['sleep_guard_mode'] as String?,
          sleepSnoozeMinutes: data['sleep_snooze_minutes'] as int?,
          blockSocialMedia: data['block_social_media'] as bool?,
          blockBeforeMinutes: data['block_before_minutes'] as int?,
          alertSoundRaw: data['alert_sound_raw'] as String?,
          alertRingMode: data['alert_ring_mode'] as String?,
          ringOnSilent: data['ring_on_silent'] as bool?,
          boostVolume: data['boost_volume'] as bool?,
          customSoundName: data['custom_sound_name'] as String?,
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
      // 2. Sync to backend and prefer the fresh server record
      try {
        final remoteWird = await remoteDataSource.updateWird(wirdId, data);
        final replaced = updatedList.map((w) => w.id == wirdId ? remoteWird : w).toList();
        await localDataSource.cacheWirds(replaced);
        return Right(remoteWird);
      } catch (_) {
        await localDataSource.cacheWirds(updatedList);
        return Right(updated!);
      }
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
            isCompletedToday: result,
            todayCompletedFromPage: result ? w.todayStartPage : null,
            todayCompletedToPage: result ? w.todayEndPage : null,
            clearTodayCompletedPages: !result,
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
            isCompletedToday: newStatus,
            todayCompletedFromPage: newStatus ? w.todayStartPage : null,
            todayCompletedToPage: newStatus ? w.todayEndPage : null,
            clearTodayCompletedPages: !newStatus,
          );
        }
        return w;
      }).toList();
      await localDataSource.cacheWirds(updated);
      await offlineSyncService?.enqueueWirdToggle(
        wirdId: wirdId,
        completed: newStatus,
        logDate: todayStr,
      );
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
    final current = await localDataSource.getCachedWirds();
    final isQuran = current.any((w) => w.id == wirdId && w.type == 'quran');
    final maxPage = isQuran ? 604 : 10000;
    final nextPage = (isQuran && toPage >= 604) ? 1 : (toPage + 1).clamp(1, maxPage);
    final now = DateTime.now();
    final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    try {
      await remoteDataSource.logProgress(wirdId, {
        'from_page': fromPage,
        'to_page': toPage,
        'reading_mode': readingMode,
        'notes': notes,
      });
    } catch (_) {
      await offlineSyncService?.enqueueWirdLog(
        wirdId: wirdId,
        fromPage: fromPage,
        toPage: toPage,
        readingMode: readingMode,
        notes: notes,
      );
    }

    // Update local cache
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

    try {
      await remoteDataSource.deleteWird(wirdId);
    } catch (_) {}
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> clearAllWirds() async {
    try {
      await remoteDataSource.deleteAllWirds();
    } catch (_) {}
    await localDataSource.clearCachedWirds();
    return const Right(null);
  }
}
