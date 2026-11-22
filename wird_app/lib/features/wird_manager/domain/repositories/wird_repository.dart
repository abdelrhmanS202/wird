import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/wird_entity.dart';

abstract class WirdRepository {
  Future<Either<Failure, List<WirdEntity>>> getWirds();
  Future<Either<Failure, WirdEntity>> createWird(Map<String, dynamic> data);
  Future<Either<Failure, WirdEntity>> updateWird(int wirdId, Map<String, dynamic> data);
  Future<Either<Failure, bool>> toggleComplete(int wirdId);
  Future<Either<Failure, WirdEntity>> logProgress({
    required int wirdId,
    required int fromPage,
    required int toPage,
    String readingMode = 'in_app',
    String? notes,
  });
  Future<Either<Failure, void>> setPendingPledge({
    required int wirdId,
    required bool pending,
  });
  Future<Either<Failure, void>> deleteWird(int wirdId);
  Future<Either<Failure, void>> clearAllWirds();
}
