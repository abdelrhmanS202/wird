import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/khatmah_entity.dart';
import '../repositories/khatmah_repository.dart';

class GetCurrentKhatmahUseCase implements UseCase<KhatmahEntity, NoParams> {
  final KhatmahRepository repository;

  GetCurrentKhatmahUseCase(this.repository);

  @override
  Future<Either<Failure, KhatmahEntity>> call(NoParams params) async {
    return await repository.getCurrentKhatmah();
  }
}
