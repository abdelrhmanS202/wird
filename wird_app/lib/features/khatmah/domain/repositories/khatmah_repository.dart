import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/khatmah_entity.dart';

abstract class KhatmahRepository {
  Future<Either<Failure, KhatmahEntity>> getCurrentKhatmah();
  Future<Either<Failure, List<KhatmahEntity>>> getAllKhatmahs();
  Future<Either<Failure, KhatmahEntity>> createKhatmah({
    required int targetDays,
    required int startPage,
    String? title,
  });
  Future<Either<Failure, KhatmahEntity>> setActiveKhatmah(int id);
  Future<Either<Failure, void>> deleteKhatmah(int id);
  Future<Either<Failure, KhatmahEntity>> logKhatmahProgress({
    required int fromPage,
    required int toPage,
    String? notes,
  });
}
