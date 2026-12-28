import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserEntity>> login({required String email, required String password});
  Future<Either<Failure, UserEntity>> register({required String name, required String email, required String password});
  Future<Either<Failure, UserEntity>> googleLogin({required String name, required String email, String? idToken});
  Future<Either<Failure, UserEntity>> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
  });
  Future<Either<Failure, UserEntity>> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  });
  Future<Either<Failure, void>> deleteAccount({String? currentPassword});
  Future<Either<Failure, void>> logout();
  Future<void> handleSessionExpired();
  Future<Either<Failure, UserEntity?>> getCachedUser();
  Future<Either<Failure, UserEntity>> saveGuestUser();
}
