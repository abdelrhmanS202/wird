import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../prayer_times/services/notification_service.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> login({required String email, required String password});
  Future<UserModel> register({required String name, required String email, required String password});
  Future<UserModel> googleLogin({required String name, required String email, String? idToken});
  Future<UserModel> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
  });
  Future<UserModel> updateSettings({
    String? locale,
    String? timezone,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  });
  Future<void> deleteAccount({String? currentPassword});
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiConsumer apiConsumer;

  AuthRemoteDataSourceImpl({required this.apiConsumer});

  Future<String?> _detectDeviceTimezone() async {
    try {
      final tz = await NotificationService.instance.getDeviceTimezoneName();
      if (tz != null && tz.isNotEmpty && tz.contains('/')) {
        return tz;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<UserModel> login({required String email, required String password}) async {
    final response = await apiConsumer.post(
      ApiEndpoints.login,
      body: {'email': email, 'password': password},
    );
    final data = response['data'] as Map<String, dynamic>;
    final userJson = data['user'] as Map<String, dynamic>;
    final token = data['token'] as String;
    return UserModel.fromJson(userJson, token: token);
  }

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final tz = await _detectDeviceTimezone();
    final body = <String, dynamic>{
      'name': name,
      'email': email,
      'password': password,
    };
    if (tz != null) body['timezone'] = tz;

    final response = await apiConsumer.post(
      ApiEndpoints.register,
      body: body,
    );
    final data = response['data'] as Map<String, dynamic>;
    final userJson = data['user'] as Map<String, dynamic>;
    final token = data['token'] as String;
    return UserModel.fromJson(userJson, token: token);
  }

  @override
  Future<UserModel> googleLogin({
    required String name,
    required String email,
    String? idToken,
  }) async {
    final tz = await _detectDeviceTimezone();
    final body = <String, dynamic>{
      'name': name,
      'email': email,
    };
    if (idToken != null) {
      body['id_token'] = idToken;
    }
    if (tz != null) {
      body['timezone'] = tz;
    }

    final response = await apiConsumer.post(
      ApiEndpoints.googleLogin,
      body: body,
    );
    final data = response['data'] as Map<String, dynamic>;
    final userJson = data['user'] as Map<String, dynamic>;
    final token = data['token'] as String;
    return UserModel.fromJson(userJson, token: token);
  }

  @override
  Future<UserModel> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'email': email,
    };
    if (currentPassword != null && currentPassword.isNotEmpty) {
      body['current_password'] = currentPassword;
    }
    final response = await apiConsumer.put(
      ApiEndpoints.authProfile,
      body: body,
    );
    final userJson = response['data'] as Map<String, dynamic>;
    return UserModel.fromJson(userJson);
  }

  @override
  Future<UserModel> updateSettings({
    String? locale,
    String? timezone,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    final body = <String, dynamic>{};
    if (locale != null) body['locale'] = locale;
    if (timezone != null && timezone.isNotEmpty) body['timezone'] = timezone;
    if (themeMode != null) body['theme_mode'] = themeMode;
    if (notificationsEnabled != null) body['notifications_enabled'] = notificationsEnabled;
    if (soundEnabled != null) body['sound_enabled'] = soundEnabled;

    final response = await apiConsumer.put(
      ApiEndpoints.authSettings,
      body: body,
    );
    final userJson = response['data'] as Map<String, dynamic>;
    return UserModel.fromJson(userJson);
  }

  @override
  Future<void> deleteAccount({String? currentPassword}) async {
    final body = (currentPassword != null && currentPassword.isNotEmpty)
        ? {'current_password': currentPassword}
        : null;
    await apiConsumer.delete(ApiEndpoints.deleteAccount, body: body);
  }

  @override
  Future<void> logout() async {
    await apiConsumer.post(ApiEndpoints.logout);
  }
}
