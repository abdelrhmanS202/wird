import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginParams extends Equatable {
  final String email;
  final String password;
  const LoginParams({required this.email, required this.password});
  @override
  List<Object> get props => [email, password];
}

class LoginUseCase implements UseCase<UserEntity, LoginParams> {
  final AuthRepository repository;
  LoginUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(LoginParams params) async {
    return await repository.login(email: params.email, password: params.password);
  }
}

class RegisterParams extends Equatable {
  final String name;
  final String email;
  final String password;
  const RegisterParams({required this.name, required this.email, required this.password});
  @override
  List<Object> get props => [name, email, password];
}

class RegisterUseCase implements UseCase<UserEntity, RegisterParams> {
  final AuthRepository repository;
  RegisterUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(RegisterParams params) async {
    return await repository.register(
      name: params.name,
      email: params.email,
      password: params.password,
    );
  }
}

class GoogleLoginParams extends Equatable {
  final String name;
  final String email;
  final String? idToken;
  const GoogleLoginParams({required this.name, required this.email, this.idToken});
  @override
  List<Object?> get props => [name, email, idToken];
}

class GoogleLoginUseCase implements UseCase<UserEntity, GoogleLoginParams> {
  final AuthRepository repository;
  GoogleLoginUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(GoogleLoginParams params) async {
    return await repository.googleLogin(
      name: params.name,
      email: params.email,
      idToken: params.idToken,
    );
  }
}

class LogoutUseCase implements UseCase<void, NoParams> {
  final AuthRepository repository;
  LogoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) async {
    return await repository.logout();
  }
}

class GetCachedUserUseCase implements UseCase<UserEntity?, NoParams> {
  final AuthRepository repository;
  GetCachedUserUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity?>> call(NoParams params) async {
    return await repository.getCachedUser();
  }
}
