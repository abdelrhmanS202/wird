import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

abstract class AuthLocalDataSource {
  Future<UserModel?> getCachedUser();
  Future<void> cacheUser(UserModel user);
  Future<void> clearCache();
  Future<String?> getSavedToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
}

const String cachedUserKey = 'CACHED_AUTH_USER';
const String authTokenKey = 'AUTH_TOKEN';

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SharedPreferences sharedPreferences;

  AuthLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<UserModel?> getCachedUser() async {
    final jsonStr = sharedPreferences.getString(cachedUserKey);
    if (jsonStr != null) {
      final token = sharedPreferences.getString(authTokenKey);
      final model = UserModel.fromJson(json.decode(jsonStr) as Map<String, dynamic>);
      if (token != null && (model.token == null || model.token!.isEmpty)) {
        return model.copyWith(token: token);
      }
      return model;
    }
    return null;
  }

  @override
  Future<void> cacheUser(UserModel user) async {
    await sharedPreferences.setString(cachedUserKey, json.encode(user.toJson()));
    if (user.token != null && user.token!.isNotEmpty) {
      await saveToken(user.token!);
    }
  }

  @override
  Future<void> clearCache() async {
    await sharedPreferences.remove(cachedUserKey);
    await clearToken();
  }

  @override
  Future<String?> getSavedToken() async {
    return sharedPreferences.getString(authTokenKey);
  }

  @override
  Future<void> saveToken(String token) async {
    await sharedPreferences.setString(authTokenKey, token);
  }

  @override
  Future<void> clearToken() async {
    await sharedPreferences.remove(authTokenKey);
  }
}
