import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/hifz_usecases.dart';
import 'hifz_state.dart';

class HifzCubit extends Cubit<HifzState> {
  final GetCurrentHifzPlanUseCase getCurrentHifzPlanUseCase;
  final GetAllHifzPlansUseCase getAllHifzPlansUseCase;
  final CreateHifzPlanUseCase createHifzPlanUseCase;
  final RecordHifzSessionUseCase recordHifzSessionUseCase;
  final ActivateHifzPlanUseCase activateHifzPlanUseCase;
  final DeleteHifzPlanUseCase deleteHifzPlanUseCase;

  HifzCubit({
    required this.getCurrentHifzPlanUseCase,
    required this.getAllHifzPlansUseCase,
    required this.createHifzPlanUseCase,
    required this.recordHifzSessionUseCase,
    required this.activateHifzPlanUseCase,
    required this.deleteHifzPlanUseCase,
  }) : super(HifzInitial());

  Future<void> loadCurrentPlan() async {
    if (isClosed) return;
    emit(HifzLoading());
    final currentRes = await getCurrentHifzPlanUseCase();
    if (isClosed) return;

    final currentPlan = currentRes.fold(
      (failure) {
        emit(HifzError(failure.message));
        return null;
      },
      (plan) => plan,
    );
    if (currentPlan == null) return;

    final allRes = await getAllHifzPlansUseCase();
    if (isClosed) return;

    allRes.fold(
      (_) => emit(HifzLoaded(activePlan: currentPlan, allPlans: [currentPlan])),
      (plans) => emit(
        HifzLoaded(
          activePlan: currentPlan,
          allPlans: plans.isNotEmpty ? plans : [currentPlan],
        ),
      ),
    );
  }

  Future<void> createNewPlan({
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
    if (isClosed) return;
    emit(HifzLoading());
    final result = await createHifzPlanUseCase(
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
    if (isClosed) return;

    final ok = result.fold(
      (failure) {
        emit(HifzError(failure.message));
        return false;
      },
      (_) => true,
    );
    if (ok) {
      await loadCurrentPlan();
    }
  }

  Future<void> recordSession({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  }) async {
    if (isClosed) return;
    final result = await recordHifzSessionUseCase(
      planId: planId,
      sessionType: sessionType,
      repetitionsCompleted: repetitionsCompleted,
      durationSeconds: durationSeconds,
      testScore: testScore,
    );
    if (isClosed) return;

    final updatedPlan = result.fold(
      (failure) {
        emit(HifzError(failure.message));
        return null;
      },
      (plan) => plan,
    );
    if (updatedPlan == null) return;

    if (state is HifzLoaded) {
      final current = state as HifzLoaded;
      final updatedList = current.allPlans.map((p) {
        return p.id == updatedPlan.id ? updatedPlan : p;
      }).toList();
      final justCompleted =
          updatedPlan.isCompleted && !current.activePlan.isCompleted;
      emit(
        current.copyWith(
          activePlan: updatedPlan,
          allPlans: updatedList,
          justCelebratedCompletion: justCompleted,
        ),
      );
    } else {
      await loadCurrentPlan();
    }
  }

  Future<void> activatePlan(int planId) async {
    if (isClosed) return;
    emit(HifzLoading());
    final result = await activateHifzPlanUseCase(planId);
    if (isClosed) return;

    final ok = result.fold(
      (failure) {
        emit(HifzError(failure.message));
        return false;
      },
      (_) => true,
    );
    if (ok) {
      await loadCurrentPlan();
    }
  }

  Future<void> deletePlan(int planId) async {
    if (isClosed) return;
    emit(HifzLoading());
    final result = await deleteHifzPlanUseCase(planId);
    if (isClosed) return;

    final ok = result.fold(
      (failure) {
        emit(HifzError(failure.message));
        return false;
      },
      (_) => true,
    );
    if (ok) {
      await loadCurrentPlan();
    }
  }
}
