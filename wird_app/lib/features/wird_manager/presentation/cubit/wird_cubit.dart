import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_widget_service.dart';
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
  final ClearAllWirdsUseCase? clearAllWirdsUseCase;

  WirdCubit({
    required this.getWirdsUseCase,
    required this.createWirdUseCase,
    required this.updateWirdUseCase,
    required this.toggleWirdCompleteUseCase,
    required this.logWirdProgressUseCase,
    required this.setPendingPledgeUseCase,
    required this.deleteWirdUseCase,
    this.clearAllWirdsUseCase,
  }) : super(WirdInitial());

  List<WirdEntity> _deduplicateEntities(List<WirdEntity> list) {
    final seenIds = <int>{};
    final seenKeys = <String>{};
    final result = <WirdEntity>[];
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

  Future<Map<String, dynamic>> _loadCustomConfigForTitle(String title, String type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('wird_custom_configs_json');
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final cfg = map[title];
        if (cfg is Map<String, dynamic>) {
          return {
            'block_social_media': cfg['blockSocialMedia'] ?? (type == 'sleep'),
            'block_before_minutes': cfg['blockBeforeMinutes'] ?? 0,
            'alert_sound_raw': cfg['alertSoundRaw'],
            'alert_ring_mode': cfg['alertRingMode'] ?? 'app_sound',
            'ring_on_silent': cfg['ringOnSilent'] ?? false,
            'boost_volume': false,
            'custom_sound_name': cfg['customSoundName'],
          };
        }
      }
    } catch (_) {}
    return {
      'block_social_media': type == 'sleep',
      'block_before_minutes': 0,
      'alert_ring_mode': 'app_sound',
      'ring_on_silent': false,
      'boost_volume': false,
    };
  }

  Future<void> loadWirds() async {
    if (isClosed) return;
    emit(WirdLoading());
    final result = await getWirdsUseCase(NoParams());
    if (isClosed) return;
    result.fold(
      (failure) => emit(WirdError(failure.message)),
      (wirds) {
        final clean = _deduplicateEntities(wirds);
        emit(WirdLoaded(clean));
        NotificationService.instance.scheduleWirds(clean);
        WirdWidgetService.updateWidgetData(wirds: clean);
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
    String sleepGuardMode = 'auto_block',
    int sleepSnoozeMinutes = 10,
    int targetUnits = 1,
    String unitLabel = 'صفحة',
    String frequency = 'daily',
    List<int> selectedDays = const [],
    String durationPlan = 'lifetime',
    String? mediaLink,
    int currentPage = 1,
  }) async {
    final Map<String, dynamic> customCfg = await _loadCustomConfigForTitle(title, type);
    final body = {
      'title': title,
      'type': type,
      'schedule_type': scheduleType,
      'fixed_time': fixedTime,
      'prayer_name': prayerName,
      'offset_minutes': offsetMinutes,
      'pre_alarm_minutes': preAlarmMinutes,
      'sleep_guard_mode': sleepGuardMode,
      'sleep_snooze_minutes': sleepSnoozeMinutes,
      ...customCfg,
      'target_units': targetUnits,
      'unit_label': unitLabel,
      'frequency': frequency,
      'selected_days': selectedDays,
      'duration_plan': durationPlan,
      'media_link': mediaLink,
      'current_page': currentPage,
    };

    final result = await createWirdUseCase(body);
    if (isClosed) return;
    result.fold(
      (failure) {
        if (state is! WirdLoaded) {
          emit(WirdError(failure.message));
        }
      },
      (createdWird) {
        final currentState = state;
        final currentList = currentState is WirdLoaded ? currentState.wirds : <WirdEntity>[];
        final cleanType = createdWird.type.toLowerCase().trim();
        final cleanTitle = createdWird.title.toLowerCase().trim();

        final updatedList = [
          createdWird,
          ...currentList.where((w) {
            if (w.id == createdWird.id) return false;
            final wType = w.type.toLowerCase().trim();
            final wTitle = w.title.toLowerCase().trim();
            if (wType == cleanType && wTitle == cleanTitle) return false;
            return true;
          }),
        ];
        emit(WirdLoaded(updatedList));
        WirdWidgetService.updateWidgetData(wirds: updatedList);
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
    String sleepGuardMode = 'auto_block',
    int sleepSnoozeMinutes = 10,
    int targetUnits = 1,
    String unitLabel = 'صفحة',
    String frequency = 'daily',
    List<int> selectedDays = const [],
    String durationPlan = 'lifetime',
    String? mediaLink,
    int currentPage = 1,
  }) async {
    final Map<String, dynamic> customCfg = await _loadCustomConfigForTitle(title, type);
    final body = {
      'title': title,
      'type': type,
      'schedule_type': scheduleType,
      'fixed_time': fixedTime,
      'prayer_name': prayerName,
      'offset_minutes': offsetMinutes,
      'pre_alarm_minutes': preAlarmMinutes,
      'sleep_guard_mode': sleepGuardMode,
      'sleep_snooze_minutes': sleepSnoozeMinutes,
      ...customCfg,
      'target_units': targetUnits,
      'unit_label': unitLabel,
      'frequency': frequency,
      'selected_days': selectedDays,
      'duration_plan': durationPlan,
      'media_link': mediaLink,
      'current_page': currentPage,
    };

    final result = await updateWirdUseCase(wirdId, body);
    if (isClosed) return;
    result.fold(
      (failure) {
        // Keep existing loaded list visible and re-sync from server/cache
        if (state is WirdLoaded) {
          loadWirds();
        } else {
          if (!isClosed) emit(WirdError(failure.message));
        }
      },
      (updatedWird) {
        final currentState = state;
        if (currentState is WirdLoaded) {
          final updatedList = currentState.wirds.map((w) => w.id == wirdId ? updatedWird : w).toList();
          if (!isClosed) emit(WirdLoaded(updatedList));
          WirdWidgetService.updateWidgetData(wirds: updatedList);
          NotificationService.instance.scheduleWirds(updatedList);
        } else {
          loadWirds();
        }
      },
    );
  }

  /// Idempotently marks a wird as completed today (no-op if already completed).
  Future<void> markCompletedToday(int wirdId) async {
    final currentState = state;
    if (currentState is WirdLoaded) {
      final matching = currentState.wirds.where((w) => w.id == wirdId);
      if (matching.isEmpty || matching.first.isCompletedToday) return;
      await toggleComplete(wirdId);
    }
  }

  Future<void> toggleComplete(int wirdId) async {
    if (isClosed) return;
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
            sleepGuardMode: w.sleepGuardMode,
            sleepSnoozeMinutes: w.sleepSnoozeMinutes,
            blockSocialMedia: w.blockSocialMedia,
            blockBeforeMinutes: w.blockBeforeMinutes,
            alertSoundRaw: w.alertSoundRaw,
            alertRingMode: w.alertRingMode,
            ringOnSilent: w.ringOnSilent,
            boostVolume: w.boostVolume,
            customSoundName: w.customSoundName,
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
      WirdWidgetService.updateWidgetData(wirds: updatedList);

      if (targetQuranNewCompleted != null) {
        if (targetQuranNewCompleted == true) {
          WirdAuditSyncHelper.markQuranWirdCompletedToday(source: 'daily_wird');
        } else {
          WirdAuditSyncHelper.markQuranWirdUncompletedToday();
        }
      }

      NotificationService.instance.cancelWirdAlarms(wirdId);
      NotificationService.instance.scheduleWirds(updatedList);

      // Trigger background sync with rollback on failure
      final toggleResult = await toggleWirdCompleteUseCase(wirdId);
      if (isClosed) return;
      toggleResult.fold(
        (failure) {
          if (!isClosed) emit(WirdError(failure.message));
          loadWirds();
        },
        (_) {},
      );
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
    if (isClosed) return null;

    return result.fold(
      (failure) {
        if (!isClosed) emit(WirdError(failure.message));
        return null;
      },
      (updatedWird) {
        final currentState = state;
        if (currentState is WirdLoaded) {
          final updatedList = currentState.wirds.map((w) {
            return w.id == wirdId ? updatedWird : w;
          }).toList();
          if (!isClosed) emit(WirdLoaded(updatedList));
          WirdWidgetService.updateWidgetData(wirds: updatedList);

          NotificationService.instance.cancelWirdAlarms(wirdId);
          NotificationService.instance.scheduleWirds(updatedList);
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
    if (isClosed) return;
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
            sleepGuardMode: w.sleepGuardMode,
            sleepSnoozeMinutes: w.sleepSnoozeMinutes,
            blockSocialMedia: w.blockSocialMedia,
            blockBeforeMinutes: w.blockBeforeMinutes,
            alertSoundRaw: w.alertSoundRaw,
            alertRingMode: w.alertRingMode,
            ringOnSilent: w.ringOnSilent,
            boostVolume: w.boostVolume,
            customSoundName: w.customSoundName,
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
      WirdWidgetService.updateWidgetData(wirds: updatedList);
    }
  }

  Future<void> removeWird(int wirdId) async {
    NotificationService.instance.cancelWirdAlarms(wirdId);
    await deleteWirdUseCase(wirdId);
    if (isClosed) return;
    final currentState = state;
    if (currentState is WirdLoaded) {
      final updatedList = currentState.wirds.where((w) => w.id != wirdId).toList();
      if (!isClosed) emit(WirdLoaded(updatedList));
      WirdWidgetService.updateWidgetData(wirds: updatedList);
      NotificationService.instance.scheduleWirds(updatedList);
    } else {
      loadWirds();
    }
  }

  Future<void> clearAllWirds() async {
    final currentState = state;
    if (currentState is WirdLoaded) {
      for (final wird in currentState.wirds) {
        NotificationService.instance.cancelWirdAlarms(wird.id);
      }
    }
    if (clearAllWirdsUseCase != null) {
      await clearAllWirdsUseCase!(NoParams());
    } else if (currentState is WirdLoaded) {
      for (final wird in currentState.wirds) {
        await deleteWirdUseCase(wird.id);
      }
    }
    if (isClosed) return;
    emit(const WirdLoaded([]));
    WirdWidgetService.updateWidgetData(wirds: const []);
    NotificationService.instance.scheduleWirds([]);
  }
}
