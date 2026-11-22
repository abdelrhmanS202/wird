import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/khatmah_entity.dart';
import '../repositories/khatmah_repository.dart';

class GetAllKhatmahsUseCase implements UseCase<List<KhatmahEntity>, NoParams> {
  final KhatmahRepository repository;

  GetAllKhatmahsUseCase(this.repository);

  @override
  Future<Either<Failure, List<KhatmahEntity>>> call(NoParams params) async {
    return await repository.getAllKhatmahs();
  }
}
