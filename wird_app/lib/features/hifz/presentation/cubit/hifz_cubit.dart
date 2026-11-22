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
    emit(HifzLoading());
    final currentRes = await getCurrentHifzPlanUseCase();
    currentRes.fold(
      (failure) => emit(HifzError(failure.message)),
      (currentPlan) async {
        final allRes = await getAllHifzPlansUseCase();
        allRes.fold(
          (_) => emit(HifzLoaded(activePlan: currentPlan, allPlans: [currentPlan])),
          (plans) => emit(
            HifzLoaded(
              activePlan: currentPlan,
              allPlans: plans.isNotEmpty ? plans : [currentPlan],
            ),
          ),
        );
      },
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
    result.fold(
      (failure) => emit(HifzError(failure.message)),
      (_) => loadCurrentPlan(),
    );
  }

  Future<void> recordSession({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  }) async {
    final result = await recordHifzSessionUseCase(
      planId: planId,
      sessionType: sessionType,
      repetitionsCompleted: repetitionsCompleted,
      durationSeconds: durationSeconds,
      testScore: testScore,
    );
    result.fold(
      (failure) => emit(HifzError(failure.message)),
      (updatedPlan) {
        if (state is HifzLoaded) {
          final current = state as HifzLoaded;
          final updatedList = current.allPlans.map((p) {
            return p.id == updatedPlan.id ? updatedPlan : p;
          }).toList();
          final justCompleted = updatedPlan.isCompleted &&
              !current.activePlan.isCompleted;
          emit(
            current.copyWith(
              activePlan: updatedPlan,
              allPlans: updatedList,
              justCelebratedCompletion: justCompleted,
            ),
          );
        } else {
          loadCurrentPlan();
        }
      },
    );
  }

  Future<void> activatePlan(int planId) async {
    emit(HifzLoading());
    final result = await activateHifzPlanUseCase(planId);
    result.fold(
      (failure) => emit(HifzError(failure.message)),
      (_) => loadCurrentPlan(),
    );
  }

  Future<void> deletePlan(int planId) async {
    emit(HifzLoading());
    final result = await deleteHifzPlanUseCase(planId);
    result.fold(
      (failure) => emit(HifzError(failure.message)),
      (_) => loadCurrentPlan(),
    );
  }
}
