import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../repositories/khatmah_repository.dart';

class DeleteKhatmahUseCase implements UseCase<void, int> {
  final KhatmahRepository repository;

  DeleteKhatmahUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(int id) async {
    return await repository.deleteKhatmah(id);
  }
}
