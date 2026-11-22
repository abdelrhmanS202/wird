import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../prayer_times/services/notification_service.dart';
import '../../domain/entities/wird_entity.dart';
import '../../domain/usecases/wird_usecases.dart';
import 'wird_state.dart';

class WirdCubit extends Cubit<WirdState> {
  final GetWirdsUseCase getWirdsUseCase;
  final CreateWirdUseCase createWirdUseCase;
  final UpdateWirdUseCase updateWirdUseCase;
  final ToggleWirdCompleteUseCase toggleWirdCompleteUseCase;
  final LogWirdProgressUseCase logWirdProgressUseCase;
  final SetPendingPledgeUseCase setPendingPledgeUseCase;
  final DeleteWirdUseCase deleteWirdUseCase;

  WirdCubit({
    required this.getWirdsUseCase,
    required this.createWirdUseCase,
    required this.updateWirdUseCase,
    required this.toggleWirdCompleteUseCase,
    required this.logWirdProgressUseCase,
    required this.setPendingPledgeUseCase,
    required this.deleteWirdUseCase,
  }) : super(WirdInitial());

  Future<void> loadWirds() async {
    emit(WirdLoading());
    final result = await getWirdsUseCase(NoParams());
    result.fold(
      (failure) => emit(WirdError(failure.message)),
      (wirds) {
        emit(WirdLoaded(wirds));
        NotificationService.instance.scheduleWirds(wirds);
      },
    );
  }

  Future<void> addNewWird({
    required String title,
    required String type,
    String scheduleType = 'fixed_time',
    String? fixedTime,
    String? prayerName,
    int offsetMinutes = 0,
    int preAlarmMinutes = 10,
    int targetUnits = 1,
    String unitLabel = 'صفحة',
    String frequency = 'daily',
    List<int> selectedDays = const [],
    String durationPlan = 'lifetime',
    String? mediaLink,
    int currentPage = 1,
  }) async {
    final body = {
      'title': title,
      'type': type,
      'schedule_type': scheduleType,
      'fixed_time': fixedTime,
      'prayer_name': prayerName,
      'offset_minutes': offsetMinutes,
      'pre_alarm_minutes': preAlarmMinutes,
      'target_units': targetUnits,
      'unit_label': unitLabel,
      'frequency': frequency,
      'selected_days': selectedDays,
      'duration_plan': durationPlan,
      'media_link': mediaLink,
      'current_page': currentPage,
    };

    final result = await createWirdUseCase(body);
    result.fold(
      (failure) => emit(WirdError(failure.message)),
      (createdWird) {
        final currentState = state;
        final currentList = currentState is WirdLoaded ? currentState.wirds : <WirdEntity>[];
        final updatedList = [createdWird, ...currentList.where((w) => w.id != createdWird.id)];
        emit(WirdLoaded(updatedList));
        NotificationService.instance.scheduleWirds(updatedList);
      },
    );
  }

  Future<void> updateExistingWird({
    required int wirdId,
    required String title,
    required String type,
    String scheduleType = 'fixed_time',
    String? fixedTime,
    String? prayerName,
    int offsetMinutes = 0,
    int preAlarmMinutes = 10,
    int targetUnits = 1,
    String unitLabel = 'صفحة',
    String frequency = 'daily',
    List<int> selectedDays = const [],
    String durationPlan = 'lifetime',
    String? mediaLink,
    int currentPage = 1,
  }) async {
    final body = {
      'title': title,
      'type': type,
      'schedule_type': scheduleType,
      'fixed_time': fixedTime,
      'prayer_name': prayerName,
      'offset_minutes': offsetMinutes,
      'pre_alarm_minutes': preAlarmMinutes,
      'target_units': targetUnits,
      'unit_label': unitLabel,
      'frequency': frequency,
      'selected_days': selectedDays,
      'duration_plan': durationPlan,
      'media_link': mediaLink,
      'current_page': currentPage,
    };

    final result = await updateWirdUseCase(wirdId, body);
    result.fold(
      (failure) => emit(WirdError(failure.message)),
      (updatedWird) {
        final currentState = state;
        if (currentState is WirdLoaded) {
          final updatedList = currentState.wirds.map((w) => w.id == wirdId ? updatedWird : w).toList();
          emit(WirdLoaded(updatedList));
          NotificationService.instance.scheduleWirds(updatedList);
        } else {
          loadWirds();
        }
      },
    );
  }

  Future<void> toggleComplete(int wirdId) async {
    final currentState = state;
    if (currentState is WirdLoaded) {
      final now = DateTime.now();
      final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      bool? targetQuranNewCompleted;

      // Optimistic update
      final updatedList = currentState.wirds.map((w) {
        if (w.id == wirdId) {
          final newCompleted = !w.isCompletedToday;
          final isQuran = w.type == 'quran' || w.title.contains('قرآن') || w.title.contains('مصحف');
          if (isQuran) {
            targetQuranNewCompleted = newCompleted;
          }
          return WirdEntity(
            id: w.id,
            title: w.title,
            type: w.type,
            scheduleType: w.scheduleType,
            fixedTime: w.fixedTime,
            prayerName: w.prayerName,
            offsetMinutes: w.offsetMinutes,
            preAlarmMinutes: w.preAlarmMinutes,
            targetUnits: w.targetUnits,
            unitLabel: w.unitLabel,
            frequency: w.frequency,
            selectedDays: w.selectedDays,
            durationPlan: w.durationPlan,
            mediaLink: w.mediaLink,
            currentPage: w.currentPage,
            todayCompletedFromPage: newCompleted ? w.todayStartPage : null,
            todayCompletedToPage: newCompleted ? w.todayEndPage : null,
            lastCompletedDate: newCompleted ? todayStr : null,
            pendingPhysicalPledge: false,
            isActive: w.isActive,
          );
        }
        return w;
      }).toList();
      emit(WirdLoaded(updatedList));

      if (targetQuranNewCompleted != null) {
        if (targetQuranNewCompleted == true) {
          WirdAuditSyncHelper.markQuranWirdCompletedToday(source: 'daily_wird');
        } else {
          WirdAuditSyncHelper.markQuranWirdUncompletedToday();
        }
      }

      final baseId = wirdId.abs();
      NotificationService.instance.cancel(baseId * 10);
      NotificationService.instance.cancel(baseId * 10 + 1);
      NotificationService.instance.cancel(baseId * 10 + 2);

      // Trigger background sync
      await toggleWirdCompleteUseCase(wirdId);
    }
  }

  Future<WirdEntity?> logProgress({
    required int wirdId,
    required int fromPage,
    required int toPage,
    String readingMode = 'in_app',
    String? notes,
  }) async {
    final result = await logWirdProgressUseCase(
      wirdId: wirdId,
      fromPage: fromPage,
      toPage: toPage,
      readingMode: readingMode,
      notes: notes,
    );

    return result.fold(
      (failure) {
        emit(WirdError(failure.message));
        return null;
      },
      (updatedWird) {
        final currentState = state;
        if (currentState is WirdLoaded) {
          final updatedList = currentState.wirds.map((w) {
            return w.id == wirdId ? updatedWird : w;
          }).toList();
          emit(WirdLoaded(updatedList));

          final baseId = wirdId.abs();
          NotificationService.instance.cancel(baseId * 10);
          NotificationService.instance.cancel(baseId * 10 + 1);
          NotificationService.instance.cancel(baseId * 10 + 2);
        } else {
          loadWirds();
        }

        final isQuran = updatedWird.type == 'quran' ||
            updatedWird.title.contains('قرآن') ||
            updatedWird.title.contains('مصحف');
        if (isQuran) {
          final source = readingMode == 'physical_mushaf' ? 'physical_mushaf_pledge' : 'daily_wird';
          WirdAuditSyncHelper.markQuranWirdCompletedToday(source: source);
        }

        return updatedWird;
      },
    );
  }

  Future<void> setPendingPhysicalPledge({
    required int wirdId,
    required bool pending,
  }) async {
    await setPendingPledgeUseCase(wirdId: wirdId, pending: pending);
    final currentState = state;
    if (currentState is WirdLoaded) {
      final updatedList = currentState.wirds.map((w) {
        if (w.id == wirdId) {
          return WirdEntity(
            id: w.id,
            title: w.title,
            type: w.type,
            scheduleType: w.scheduleType,
            fixedTime: w.fixedTime,
            prayerName: w.prayerName,
            offsetMinutes: w.offsetMinutes,
            preAlarmMinutes: w.preAlarmMinutes,
            targetUnits: w.targetUnits,
            unitLabel: w.unitLabel,
            frequency: w.frequency,
            selectedDays: w.selectedDays,
            durationPlan: w.durationPlan,
            mediaLink: w.mediaLink,
            currentPage: w.currentPage,
            todayCompletedFromPage: w.todayCompletedFromPage,
            todayCompletedToPage: w.todayCompletedToPage,
            lastCompletedDate: w.lastCompletedDate,
            pendingPhysicalPledge: pending,
            isActive: w.isActive,
          );
        }
        return w;
      }).toList();
      emit(WirdLoaded(updatedList));
    }
  }

  Future<void> removeWird(int wirdId) async {
    final baseId = wirdId.abs();
    NotificationService.instance.cancel(baseId * 10);
    NotificationService.instance.cancel(baseId * 10 + 1);
    NotificationService.instance.cancel(baseId * 10 + 2);
    await deleteWirdUseCase(wirdId);
    final currentState = state;
    if (currentState is WirdLoaded) {
      final updatedList = currentState.wirds.where((w) => w.id != wirdId).toList();
      emit(WirdLoaded(updatedList));
      NotificationService.instance.scheduleWirds(updatedList);
    } else {
      loadWirds();
    }
  }

  Future<void> clearAllWirds() async {
    final currentState = state;
    if (currentState is WirdLoaded) {
      for (final wird in currentState.wirds) {
        final baseId = wird.id.abs();
        NotificationService.instance.cancel(baseId * 10);
        NotificationService.instance.cancel(baseId * 10 + 1);
        NotificationService.instance.cancel(baseId * 10 + 2);
        deleteWirdUseCase(wird.id);
      }
    }
    emit(const WirdLoaded([]));
    NotificationService.instance.scheduleWirds([]);
  }
}
