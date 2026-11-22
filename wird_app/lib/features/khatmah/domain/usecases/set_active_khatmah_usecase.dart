import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/khatmah_entity.dart';
import '../repositories/khatmah_repository.dart';

class SetActiveKhatmahUseCase implements UseCase<KhatmahEntity, int> {
  final KhatmahRepository repository;

  SetActiveKhatmahUseCase(this.repository);

  @override
  Future<Either<Failure, KhatmahEntity>> call(int id) async {
    return await repository.setActiveKhatmah(id);
  }
}
