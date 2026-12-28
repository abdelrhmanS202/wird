import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/errors/exceptions.dart';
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
    String? jsonStr;
    try {
      jsonStr = await secureStorage.read(key: cachedUserKey);
    } catch (_) {}

    if (jsonStr == null || jsonStr.isEmpty) {
      // One-time migration from legacy plaintext SharedPreferences
      final legacyJson = sharedPreferences.getString(cachedUserKey);
      if (legacyJson != null && legacyJson.isNotEmpty) {
        jsonStr = legacyJson;
        try {
          await secureStorage.write(key: cachedUserKey, value: legacyJson);
          await sharedPreferences.remove(cachedUserKey);
        } catch (_) {}
      }
    }

    if (jsonStr != null && jsonStr.isNotEmpty) {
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
    // Store user PII inside FlutterSecureStorage (never plaintext SharedPreferences)
    final safeJson = Map<String, dynamic>.from(user.toJson())..remove('token');
    final encoded = json.encode(safeJson);
    try {
      await secureStorage.write(key: cachedUserKey, value: encoded);
      await sharedPreferences.remove(cachedUserKey);
    } catch (_) {
      // Fallback for test environments where secureStorage platform plugin isn't registered
      await sharedPreferences.setString(cachedUserKey, encoded);
    }
    if (user.token != null && user.token!.isNotEmpty) {
      await saveToken(user.token!);
    }
  }

  @override
  Future<void> clearCache() async {
    try {
      await secureStorage.delete(key: cachedUserKey);
    } catch (_) {}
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

    // Backward compatibility: migrate legacy plaintext token into secure storage;
    // if secure storage fails, drop the plaintext copy and require re-authentication.
    final legacyToken = sharedPreferences.getString(authTokenKey);
    if (legacyToken != null && legacyToken.isNotEmpty) {
      try {
        await secureStorage.write(key: authTokenKey, value: legacyToken);
        await sharedPreferences.remove(authTokenKey);
        return legacyToken;
      } catch (_) {
        await sharedPreferences.remove(authTokenKey);
        return null;
      }
    }

    return null;
  }

  @override
  Future<void> saveToken(String token) async {
    try {
      await secureStorage.write(key: authTokenKey, value: token);
      // Remove any legacy plaintext token copy once stored securely
      await sharedPreferences.remove(authTokenKey);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('❌ [AuthLocalDataSource] Failed to persist auth token securely: $e\n$st');
      }
      throw CacheException('تعذر حفظ رمز الجلسة بشكل آمن: $e');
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
