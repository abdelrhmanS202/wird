import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/khatmah_entity.dart';
import '../repositories/khatmah_repository.dart';

class CreateKhatmahParams extends Equatable {
  final int targetDays;
  final int startPage;
  final String? title;

  const CreateKhatmahParams({
    required this.targetDays,
    this.startPage = 1,
    this.title,
  });

  @override
  List<Object?> get props => [targetDays, startPage, title];
}

class CreateKhatmahUseCase implements UseCase<KhatmahEntity, CreateKhatmahParams> {
  final KhatmahRepository repository;

  CreateKhatmahUseCase(this.repository);

  @override
  Future<Either<Failure, KhatmahEntity>> call(CreateKhatmahParams params) async {
    return await repository.createKhatmah(
      targetDays: params.targetDays,
      startPage: params.startPage,
      title: params.title,
    );
  }
}
