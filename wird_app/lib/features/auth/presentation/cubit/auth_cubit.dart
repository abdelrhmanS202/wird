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
    debugPrint('\n══════════════════ [محاولة تسجيل دخول بالبريد] ══════════════════');
    debugPrint('📧 البريد المدخل: "$email"');
    debugPrint('🔑 طول كلمة المرور: ${password.length} أحرف');
    debugPrint('🌐 سيرفر الـ API المستهدف: ${ApiEndpoints.defaultBaseUrl}${ApiEndpoints.login}');

    emit(AuthLoading());
    final result = await loginUseCase(LoginParams(email: email, password: password));
    result.fold(
      (failure) {
        debugPrint('❌ [فشل تسجيل الدخول بالبريد]');
        debugPrint('🛑 رسالة الخطأ: ${failure.message}');
        if (failure.message.contains('بيانات الدخول غير صحيحة') || failure.message.contains('البيانات غير صحيحة')) {
          debugPrint('💡 سبب الخطأ الرئيسي:');
          debugPrint('   • البريد "$email" غير مسجل في قاعدة بيانات السيرفر (${ApiEndpoints.defaultBaseUrl}).');
          debugPrint('   • أو كلمة المرور غير متطابقة مع كلمة المرور المسجلة.');
          debugPrint('   👉 الحل: اضغط على "إنشاء حساب جديد" أسفل الشاشة وسجل بريدك وكلمة مرورك أولاً.');
        }
        debugPrint('═════════════════════════════════════════════════════════════════\n');
        emit(AuthError(failure.message));
      },
      (user) {
        debugPrint('✅ [نجاح تسجيل الدخول بالبريد]');
        debugPrint('👤 المستخدم: ${user.name} (${user.email})');
        debugPrint('🎫 تم حفظ التوكن: ${user.token != null && user.token!.isNotEmpty}');
        debugPrint('═════════════════════════════════════════════════════════════════\n');
        emit(Authenticated(user));
      },
    );
  }

  Future<void> register(String name, String email, String password) async {
    debugPrint('\n══════════════════ [محاولة إنشاء حساب جديد] ══════════════════');
    debugPrint('👤 الاسم: "$name"');
    debugPrint('📧 البريد: "$email"');
    emit(AuthLoading());
    final result = await registerUseCase(
      RegisterParams(name: name, email: email, password: password),
    );
    result.fold(
      (failure) {
        debugPrint('❌ [فشل إنشاء الحساب]');
        debugPrint('🛑 رسالة الخطأ: ${failure.message}');
        debugPrint('═════════════════════════════════════════════════════════════════\n');
        emit(AuthError(failure.message));
      },
      (user) {
        debugPrint('✅ [تم إنشاء الحساب وتسجيل الدخول بنجاح]');
        debugPrint('👤 المستخدم: ${user.name} (${user.email})');
        debugPrint('═════════════════════════════════════════════════════════════════\n');
        emit(Authenticated(user));
      },
    );
  }

  Future<void> loginWithGoogle({
    String name = 'مستخدم Google',
    String email = 'user.google@gmail.com',
    String? idToken,
  }) async {
    debugPrint('\n══════════════════ [محاولة تسجيل دخول بحساب Google] ══════════════════');
    debugPrint('👤 الاسم: "$name"');
    debugPrint('📧 البريد: "$email"');
    debugPrint('🎫 رمز التحقق (idToken): ${idToken != null ? "متوفر (${idToken.substring(0, idToken.length > 25 ? 25 : idToken.length)}...)" : "❌ غير متوفر (NULL)"}');
    debugPrint('🌐 سيرفر الـ API المستهدف: ${ApiEndpoints.defaultBaseUrl}${ApiEndpoints.googleLogin}');

    if (idToken == null || idToken.isEmpty) {
      debugPrint('⚠️ [تنبيه أمان ومصادقة من السيرفر]:');
      debugPrint('   السيرفر في الباك إند (Laravel AuthController) يتطلب "id_token" إلزامي للتحقق من هوية جوجل مع Google OAuth.');
      debugPrint('   في حال إرسال الطلب بدون id_token، سيرفض السيرفر الطلب برمز 422: "The id token field is required."');
    }

    emit(AuthLoading());
    final result = await googleLoginUseCase(
      GoogleLoginParams(
        name: name,
        email: email,
        idToken: idToken,
      ),
    );
    result.fold(
      (failure) {
        debugPrint('❌ [فشل تسجيل الدخول بحساب Google]');
        debugPrint('🛑 رسالة الخطأ المستلمة: ${failure.message}');
        if (failure.message.contains('id token') || failure.message.contains('رمز التحقق')) {
          debugPrint('💡 سبب الخطأ:');
          debugPrint('   رمز Google ID Token مفقود أو غير موثق. السيرفر يحتاج id_token معتمد من حساب Google عبر GoogleSignIn SDK.');
        }
        debugPrint('═════════════════════════════════════════════════════════════════\n');
        emit(AuthError(failure.message));
      },
      (user) {
        debugPrint('✅ [نجاح تسجيل الدخول بحساب Google]');
        debugPrint('👤 المستخدم: ${user.name} (${user.email})');
        debugPrint('🎫 تم حفظ التوكن بنجاح');
        debugPrint('═════════════════════════════════════════════════════════════════\n');
        emit(Authenticated(user));
      },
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
