import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final GoogleLoginUseCase googleLoginUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCachedUserUseCase getCachedUserUseCase;
  final AuthRepository authRepository;

  AuthCubit({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.googleLoginUseCase,
    required this.logoutUseCase,
    required this.getCachedUserUseCase,
    required this.authRepository,
  }) : super(AuthInitial());

  Future<void> checkAuthStatus() async {
    final result = await getCachedUserUseCase(NoParams());
    result.fold(
      (_) => emit(Unauthenticated()),
      (user) {
        if (user != null) {
          emit(Authenticated(user));
        } else {
          emit(Unauthenticated());
        }
      },
    );
  }

  Future<void> login(String email, String password) async {
    emit(AuthLoading());
    final result = await loginUseCase(LoginParams(email: email, password: password));
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> register(String name, String email, String password) async {
    emit(AuthLoading());
    final result = await registerUseCase(
      RegisterParams(name: name, email: email, password: password),
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> loginWithGoogle({
    String name = 'مستخدم Google',
    String email = 'user.google@gmail.com',
    String? idToken,
  }) async {
    emit(AuthLoading());
    final result = await googleLoginUseCase(
      GoogleLoginParams(
        name: name,
        email: email,
        idToken: idToken,
      ),
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> updateProfile(String name, String email) async {
    final result = await authRepository.updateProfile(name: name, email: email);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    final result = await authRepository.updateSettings(
      locale: locale,
      themeMode: themeMode,
      notificationsEnabled: notificationsEnabled,
      soundEnabled: soundEnabled,
    );
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> deleteAccount() async {
    emit(AuthLoading());
    await authRepository.deleteAccount();
    emit(Unauthenticated());
  }

  Future<void> logout() async {
    emit(AuthLoading());
    await logoutUseCase(NoParams());
    emit(Unauthenticated());
  }

  Future<void> continueAsGuest() async {
    emit(AuthLoading());
    final result = await authRepository.saveGuestUser();
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }
}
