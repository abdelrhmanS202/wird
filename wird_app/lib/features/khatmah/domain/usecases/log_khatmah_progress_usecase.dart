import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/khatmah_entity.dart';
import '../repositories/khatmah_repository.dart';

class LogProgressParams extends Equatable {
  final int fromPage;
  final int toPage;
  final String? notes;

  const LogProgressParams({
    required this.fromPage,
    required this.toPage,
    this.notes,
  });

  @override
  List<Object?> get props => [fromPage, toPage, notes];
}

class LogKhatmahProgressUseCase implements UseCase<KhatmahEntity, LogProgressParams> {
  final KhatmahRepository repository;

  LogKhatmahProgressUseCase(this.repository);

  @override
  Future<Either<Failure, KhatmahEntity>> call(LogProgressParams params) async {
    return await repository.logKhatmahProgress(
      fromPage: params.fromPage,
      toPage: params.toPage,
      notes: params.notes,
    );
  }
}
