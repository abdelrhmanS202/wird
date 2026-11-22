import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_consumer.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<UserModel> login({required String email, required String password});
  Future<UserModel> register({required String name, required String email, required String password});
  Future<UserModel> googleLogin({required String name, required String email, String? idToken});
  Future<UserModel> updateProfile({required String name, required String email});
  Future<UserModel> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  });
  Future<void> deleteAccount();
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiConsumer apiConsumer;

  AuthRemoteDataSourceImpl({required this.apiConsumer});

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
    final response = await apiConsumer.post(
      ApiEndpoints.register,
      body: {'name': name, 'email': email, 'password': password},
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
    final body = <String, dynamic>{
      'name': name,
      'email': email,
    };
    if (idToken != null) {
      body['id_token'] = idToken;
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
  Future<UserModel> updateProfile({required String name, required String email}) async {
    final response = await apiConsumer.put(
      '/auth/profile',
      body: {'name': name, 'email': email},
    );
    final userJson = response['data'] as Map<String, dynamic>;
    return UserModel.fromJson(userJson);
  }

  @override
  Future<UserModel> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    final body = <String, dynamic>{};
    if (locale != null) body['locale'] = locale;
    if (themeMode != null) body['theme_mode'] = themeMode;
    if (notificationsEnabled != null) body['notifications_enabled'] = notificationsEnabled;
    if (soundEnabled != null) body['sound_enabled'] = soundEnabled;

    final response = await apiConsumer.put(
      '/auth/settings',
      body: body,
    );
    final userJson = response['data'] as Map<String, dynamic>;
    return UserModel.fromJson(userJson);
  }

  @override
  Future<void> deleteAccount() async {
    await apiConsumer.delete('/auth/account');
  }

  @override
  Future<void> logout() async {
    await apiConsumer.post(ApiEndpoints.logout);
  }
}
