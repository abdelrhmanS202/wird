import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/api_endpoints.dart';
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
    if (isClosed) return;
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
    if (kDebugMode) {
      debugPrint('[Auth] Login attempt via ${ApiEndpoints.login}');
    }

    emit(AuthLoading());
    final result = await loginUseCase(LoginParams(email: email, password: password));
    if (isClosed) return;
    result.fold(
      (failure) {
        if (kDebugMode) debugPrint('[Auth] Login failed: ${failure.message}');
        emit(AuthError(failure.message));
      },
      (user) {
        if (kDebugMode) debugPrint('[Auth] Login succeeded for user #${user.id}');
        emit(Authenticated(user));
      },
    );
  }

  Future<void> register(String name, String email, String password) async {
    if (kDebugMode) {
      debugPrint('[Auth] Registration attempt');
    }
    emit(AuthLoading());
    final result = await registerUseCase(
      RegisterParams(name: name, email: email, password: password),
    );
    if (isClosed) return;
    result.fold(
      (failure) {
        if (kDebugMode) debugPrint('[Auth] Registration failed: ${failure.message}');
        emit(AuthError(failure.message));
      },
      (user) {
        if (kDebugMode) debugPrint('[Auth] Registration succeeded for user #${user.id}');
        emit(Authenticated(user));
      },
    );
  }

  Future<void> loginWithGoogle({
    required String name,
    required String email,
    required String idToken,
  }) async {
    if (kDebugMode) {
      debugPrint('[Auth] Google login attempt (hasIdToken=${idToken.isNotEmpty})');
    }

    emit(AuthLoading());
    final result = await googleLoginUseCase(
      GoogleLoginParams(
        name: name,
        email: email,
        idToken: idToken,
      ),
    );
    if (isClosed) return;
    result.fold(
      (failure) {
        if (kDebugMode) debugPrint('[Auth] Google login failed: ${failure.message}');
        emit(AuthError(failure.message));
      },
      (user) {
        if (kDebugMode) debugPrint('[Auth] Google login succeeded for user #${user.id}');
        emit(Authenticated(user));
      },
    );
  }

  Future<bool> updateProfile(
    String name,
    String email, {
    String? currentPassword,
  }) async {
    final previousState = state;
    final result = await authRepository.updateProfile(
      name: name,
      email: email,
      currentPassword: currentPassword,
    );
    if (isClosed) return false;
    return result.fold(
      (failure) {
        emit(AuthError(failure.message));
        if (previousState is Authenticated) {
          emit(previousState);
        }
        return false;
      },
      (user) {
        emit(Authenticated(user));
        return true;
      },
    );
  }

  Future<void> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    final previousState = state;
    final result = await authRepository.updateSettings(
      locale: locale,
      themeMode: themeMode,
      notificationsEnabled: notificationsEnabled,
      soundEnabled: soundEnabled,
    );
    if (isClosed) return;
    result.fold(
      (failure) {
        emit(AuthError(failure.message));
        if (previousState is Authenticated) {
          emit(previousState);
        }
      },
      (user) => emit(Authenticated(user)),
    );
  }

  Future<bool> deleteAccount({String? currentPassword}) async {
    final previousState = state;
    emit(AuthLoading());
    final result = await authRepository.deleteAccount(currentPassword: currentPassword);
    if (isClosed) return false;
    return result.fold(
      (failure) {
        emit(AuthError(failure.message));
        if (previousState is Authenticated) {
          emit(previousState);
        }
        return false;
      },
      (_) {
        emit(Unauthenticated());
        return true;
      },
    );
  }

  void handleUnauthorized() {
    if (isClosed) return;
    final current = state;
    if (current is Authenticated && current.user.id > 0) {
      emit(Unauthenticated());
    }
  }

  Future<void> logout() async {
    emit(AuthLoading());
    await logoutUseCase(NoParams());
    if (isClosed) return;
    emit(Unauthenticated());
  }

  Future<void> continueAsGuest() async {
    emit(AuthLoading());
    final result = await authRepository.saveGuestUser();
    if (isClosed) return;
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(Authenticated(user)),
    );
  }
}
