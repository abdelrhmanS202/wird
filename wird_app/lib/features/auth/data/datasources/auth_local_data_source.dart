import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  final FlutterSecureStorage secureStorage;

  AuthLocalDataSourceImpl({
    required this.sharedPreferences,
    FlutterSecureStorage? secureStorage,
  }) : secureStorage = secureStorage ?? const FlutterSecureStorage();

  @override
  Future<UserModel?> getCachedUser() async {
    final jsonStr = sharedPreferences.getString(cachedUserKey);
    if (jsonStr != null) {
      final token = await getSavedToken();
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
    try {
      final secureToken = await secureStorage.read(key: authTokenKey);
      if (secureToken != null && secureToken.isNotEmpty) {
        return secureToken;
      }
    } catch (_) {}

    // Backward compatibility: migrate legacy plaintext token if present
    final legacyToken = sharedPreferences.getString(authTokenKey);
    if (legacyToken != null && legacyToken.isNotEmpty) {
      try {
        await secureStorage.write(key: authTokenKey, value: legacyToken);
        await sharedPreferences.remove(authTokenKey);
      } catch (_) {}
      return legacyToken;
    }

    return null;
  }

  @override
  Future<void> saveToken(String token) async {
    try {
      await secureStorage.write(key: authTokenKey, value: token);
    } catch (_) {
      // Fallback
      await sharedPreferences.setString(authTokenKey, token);
    }
  }

  @override
  Future<void> clearToken() async {
    try {
      await secureStorage.delete(key: authTokenKey);
    } catch (_) {}
    await sharedPreferences.remove(authTokenKey);
  }
}
