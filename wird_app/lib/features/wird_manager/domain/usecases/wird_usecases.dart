import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/wird_entity.dart';
import '../repositories/wird_repository.dart';

class GetWirdsUseCase implements UseCase<List<WirdEntity>, NoParams> {
  final WirdRepository repository;
  GetWirdsUseCase(this.repository);

  @override
  Future<Either<Failure, List<WirdEntity>>> call(NoParams params) async {
    return await repository.getWirds();
  }
}

class CreateWirdUseCase implements UseCase<WirdEntity, Map<String, dynamic>> {
  final WirdRepository repository;
  CreateWirdUseCase(this.repository);

  @override
  Future<Either<Failure, WirdEntity>> call(Map<String, dynamic> params) async {
    return await repository.createWird(params);
  }
}

class UpdateWirdUseCase {
  final WirdRepository repository;
  UpdateWirdUseCase(this.repository);

  Future<Either<Failure, WirdEntity>> call(int wirdId, Map<String, dynamic> params) async {
    return await repository.updateWird(wirdId, params);
  }
}

class ToggleWirdCompleteUseCase implements UseCase<bool, int> {
  final WirdRepository repository;
  ToggleWirdCompleteUseCase(this.repository);

  @override
  Future<Either<Failure, bool>> call(int wirdId) async {
    return await repository.toggleComplete(wirdId);
  }
}

class LogWirdProgressUseCase {
  final WirdRepository repository;
  LogWirdProgressUseCase(this.repository);

  Future<Either<Failure, WirdEntity>> call({
    required int wirdId,
    required int fromPage,
    required int toPage,
    String readingMode = 'in_app',
    String? notes,
  }) async {
    return await repository.logProgress(
      wirdId: wirdId,
      fromPage: fromPage,
      toPage: toPage,
      readingMode: readingMode,
      notes: notes,
    );
  }
}

class SetPendingPledgeUseCase {
  final WirdRepository repository;
  SetPendingPledgeUseCase(this.repository);

  Future<Either<Failure, void>> call({
    required int wirdId,
    required bool pending,
  }) async {
    return await repository.setPendingPledge(
      wirdId: wirdId,
      pending: pending,
    );
  }
}

class DeleteWirdUseCase implements UseCase<void, int> {
  final WirdRepository repository;
  DeleteWirdUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(int wirdId) async {
    return await repository.deleteWird(wirdId);
  }
}

class ClearAllWirdsUseCase implements UseCase<void, NoParams> {
  final WirdRepository repository;
  ClearAllWirdsUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    return await repository.clearAllWirds();
  }
}
