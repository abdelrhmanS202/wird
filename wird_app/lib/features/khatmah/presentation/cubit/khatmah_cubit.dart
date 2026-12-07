import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/wird_audit_sync_helper.dart';
import '../../../../core/services/wird_widget_service.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/usecases/create_khatmah_usecase.dart';
import '../../domain/usecases/delete_khatmah_usecase.dart';
import '../../domain/usecases/get_all_khatmahs_usecase.dart';
import '../../domain/usecases/get_current_khatmah_usecase.dart';
import '../../domain/usecases/log_khatmah_progress_usecase.dart';
import '../../domain/usecases/set_active_khatmah_usecase.dart';
import 'khatmah_state.dart';

class KhatmahCubit extends Cubit<KhatmahState> {
  final GetCurrentKhatmahUseCase getCurrentKhatmahUseCase;
  final GetAllKhatmahsUseCase getAllKhatmahsUseCase;
  final CreateKhatmahUseCase createKhatmahUseCase;
  final LogKhatmahProgressUseCase logKhatmahProgressUseCase;
  final SetActiveKhatmahUseCase setActiveKhatmahUseCase;
  final DeleteKhatmahUseCase deleteKhatmahUseCase;

  KhatmahCubit({
    required this.getCurrentKhatmahUseCase,
    required this.getAllKhatmahsUseCase,
    required this.createKhatmahUseCase,
    required this.logKhatmahProgressUseCase,
    required this.setActiveKhatmahUseCase,
    required this.deleteKhatmahUseCase,
  }) : super(KhatmahInitial());

  Future<void> loadCurrentKhatmah() async {
    emit(KhatmahLoading());
    final currentResult = await getCurrentKhatmahUseCase(NoParams());
    final allResult = await getAllKhatmahsUseCase(NoParams());

    currentResult.fold(
      (failure) => emit(KhatmahError(failure.message)),
      (currentKhatmah) {
        final allKhatmahs = allResult.getOrElse(() => [currentKhatmah]);
        emit(KhatmahLoaded(
          khatmah: currentKhatmah,
          allKhatmahs: allKhatmahs,
        ));
        WirdWidgetService.updateWidgetData(lastReadPage: currentKhatmah.currentPage);
      },
    );
  }

  Future<void> startNewKhatmah({
    required int targetDays,
    int startPage = 1,
    String? title,
  }) async {
    emit(KhatmahLoading());
    final result = await createKhatmahUseCase(
      CreateKhatmahParams(
        targetDays: targetDays,
        startPage: startPage,
        title: title,
      ),
    );

    result.fold(
      (failure) => emit(KhatmahError(failure.message)),
      (newKhatmah) async {
        final allResult = await getAllKhatmahsUseCase(NoParams());
        final allList = allResult.getOrElse(() => [newKhatmah]);
        // Ensure newKhatmah is at front if not present
        if (!allList.any((k) => k.id == newKhatmah.id)) {
          allList.insert(0, newKhatmah);
        }
        emit(KhatmahLoaded(
          khatmah: newKhatmah,
          allKhatmahs: allList,
        ));
      },
    );
  }

  Future<void> setActiveKhatmah(int id) async {
    emit(KhatmahLoading());
    final result = await setActiveKhatmahUseCase(id);
    result.fold(
      (failure) => emit(KhatmahError(failure.message)),
      (activeKhatmah) async {
        final allResult = await getAllKhatmahsUseCase(NoParams());
        final allList = allResult.getOrElse(() => [activeKhatmah]);
        emit(KhatmahLoaded(
          khatmah: activeKhatmah,
          allKhatmahs: allList,
        ));
      },
    );
  }

  Future<void> deleteKhatmah(int id) async {
    emit(KhatmahLoading());
    final result = await deleteKhatmahUseCase(id);
    result.fold(
      (failure) => emit(KhatmahError(failure.message)),
      (_) async {
        await loadCurrentKhatmah();
      },
    );
  }

  Future<void> logProgress({
    required int fromPage,
    required int toPage,
    String? notes,
  }) async {
    final currentState = state;
    KhatmahLoaded? currentLoaded;
    if (currentState is KhatmahLoaded) {
      currentLoaded = currentState;
    }

    final result = await logKhatmahProgressUseCase(
      LogProgressParams(
        fromPage: fromPage,
        toPage: toPage,
        notes: notes,
      ),
    );

    result.fold(
      (failure) => emit(KhatmahError(failure.message)),
      (updatedKhatmah) async {
        final pagesRead = toPage - fromPage + 1;
        final target = currentLoaded?.khatmah.dailyTargetPages ?? 20;
        final previousBonus = currentLoaded?.khatmah.bonusPages ?? 0;
        final newTotalBonus = updatedKhatmah.bonusPages;
        final sessionBonus = newTotalBonus > previousBonus 
            ? (newTotalBonus - previousBonus) 
            : (pagesRead > target ? pagesRead - target : 0);

        // Synchronize with Daily Spiritual Audit
        WirdAuditSyncHelper.markQuranWirdCompletedToday(source: 'khatmah');

        final allResult = await getAllKhatmahsUseCase(NoParams());
        final allList = allResult.getOrElse(() => [updatedKhatmah]);

        emit(KhatmahLoaded(
          khatmah: updatedKhatmah,
          allKhatmahs: allList,
          justCelebratedBonus: sessionBonus > 0,
          bonusAmount: sessionBonus,
        ));
        WirdWidgetService.updateWidgetData(lastReadPage: toPage);
      },
    );
  }
}
