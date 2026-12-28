import 'dart:io';
import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/offline_sync_service.dart';
import '../../../../core/services/permission_manager_service.dart';
import '../../../../core/services/wird_widget_service.dart';
import '../../../prayer_times/services/notification_service.dart';
import '../../../wird_manager/data/datasources/wird_local_data_source.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;
  final ApiConsumer apiConsumer;
  final WirdLocalDataSource? wirdLocalDataSource;
  final OfflineSyncService? offlineSyncService;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.apiConsumer,
    this.wirdLocalDataSource,
    this.offlineSyncService,
  });

  static const Set<String> _deviceOnlyPrefKeys = {
    'APP_LOCALE_CODE',
    'APP_THEME_MODE',
    'wird_has_seen_onboarding_v1',
    'wird_permissions_drawer_shown',
    'wird_permissions_first_launch_done',
  };

  Future<void> _clearStaleSessionData() async {
    try {
      await wirdLocalDataSource?.clearCachedWirds();
    } catch (_) {}
    try {
      await offlineSyncService?.clearAllQueues();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().toList()) {
        if (!_deviceOnlyPrefKeys.contains(key)) {
          await prefs.remove(key);
        }
      }
    } catch (_) {}
    if (!kIsWeb) {
      try {
        final supportDir = await getApplicationSupportDirectory();
        final audioDir = Directory('${supportDir.path}/custom_audio_library');
        if (await audioDir.exists()) {
          await audioDir.delete(recursive: true);
        }
      } catch (_) {}
    }
    try {
      await WirdWidgetService.updateWidgetData(wirds: []);
    } catch (_) {}
    try {
      await NotificationService.instance.scheduleWirds([]);
    } catch (_) {}
    try {
      await PermissionManagerService.instance.cancelAllPrayerAlarms();
      await PermissionManagerService.instance.cancelSleepReminder();
      await PermissionManagerService.instance.stopSocialGuard();
    } catch (_) {}
  }

  Future<void> _syncDeviceTimezoneIfNeeded(UserModel user) async {
    try {
      final deviceTz = await NotificationService.instance.getDeviceTimezoneName();
      if (deviceTz != null && deviceTz.isNotEmpty && deviceTz.contains('/') && deviceTz != user.timezone) {
        final updated = await remoteDataSource.updateSettings(timezone: deviceTz);
        await localDataSource.cacheUser(updated.copyWith(token: user.token));
      }
    } catch (_) {}
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.login(email: email, password: password);
      await _clearStaleSessionData();
      if (user.token != null && user.token!.isNotEmpty) {
        await localDataSource.saveToken(user.token!);
        apiConsumer.setToken(user.token!);
      }
      await localDataSource.cacheUser(user);
      _syncDeviceTimezoneIfNeeded(user);
      return Right(user);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message ?? 'بيانات الدخول غير صحيحة'));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message ?? 'تعذر الاتصال بالخادم، يرجى التأكد من اتصال الإنترنت لتسجيل الدخول'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final user = await remoteDataSource.register(
        name: name,
        email: email,
        password: password,
      );
      await _clearStaleSessionData();
      if (user.token != null && user.token!.isNotEmpty) {
        await localDataSource.saveToken(user.token!);
        apiConsumer.setToken(user.token!);
      }
      await localDataSource.cacheUser(user);
      return Right(user);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message ?? 'فشل إنشاء الحساب، يرجى التأكد من البيانات'));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message ?? 'تعذر الاتصال بالخادم لإنشاء الحساب'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> googleLogin({
    required String name,
    required String email,
    String? idToken,
  }) async {
    try {
      final user = await remoteDataSource.googleLogin(
        name: name,
        email: email,
        idToken: idToken,
      );
      await _clearStaleSessionData();
      if (user.token != null && user.token!.isNotEmpty) {
        await localDataSource.saveToken(user.token!);
        apiConsumer.setToken(user.token!);
      }
      await localDataSource.cacheUser(user);
      _syncDeviceTimezoneIfNeeded(user);
      return Right(user);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message ?? 'فشل تسجيل الدخول بواسطة جوجل'));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message ?? 'تعذر الاتصال بالخادم لإتمام تسجيل الدخول بواسطة جوجل'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
  }) async {
    final savedToken = await localDataSource.getSavedToken();
    try {
      final user = await remoteDataSource.updateProfile(
        name: name,
        email: email,
        currentPassword: currentPassword,
      );
      final merged = (savedToken != null &&
              savedToken.isNotEmpty &&
              (user.token == null || user.token!.isEmpty))
          ? user.copyWith(token: savedToken)
          : user;
      await localDataSource.cacheUser(merged);
      return Right(merged);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message ?? 'تعذر تحديث بيانات الحساب'));
    } on NetworkException {
      return const Left(NetworkFailure('يتطلب تعديل بيانات الحساب اتصالاً بالإنترنت لتأكيد الحفظ على الخادم'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    final savedToken = await localDataSource.getSavedToken();
    try {
      final user = await remoteDataSource.updateSettings(
        locale: locale,
        themeMode: themeMode,
        notificationsEnabled: notificationsEnabled,
        soundEnabled: soundEnabled,
      );
      final merged = (savedToken != null &&
              savedToken.isNotEmpty &&
              (user.token == null || user.token!.isEmpty))
          ? user.copyWith(token: savedToken)
          : user;
      await localDataSource.cacheUser(merged);
      return Right(merged);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message ?? 'تعذر تحديث الإعدادات'));
    } on NetworkException {
      final cached = await localDataSource.getCachedUser();
      final updated = (cached ?? const UserModel(id: 1, name: '', email: '')).copyWith(
        locale: locale,
        themeMode: themeMode,
        notificationsEnabled: notificationsEnabled,
        soundEnabled: soundEnabled,
        token: (savedToken != null && savedToken.isNotEmpty) ? savedToken : cached?.token,
      );
      await localDataSource.cacheUser(updated);
      return Right(updated);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount({String? currentPassword}) async {
    try {
      final cached = await localDataSource.getCachedUser();
      final isGuest = cached == null ||
          cached.id == 0 ||
          cached.token == null ||
          cached.token!.isEmpty;

      if (!isGuest) {
        await remoteDataSource.deleteAccount(currentPassword: currentPassword);
      }
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      await localDataSource.clearCache();
      apiConsumer.clearToken();
      await _clearStaleSessionData();
      return const Right(null);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message ?? 'تعذر حذف الحساب من الخادم'));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message ?? 'تعذر الاتصال بالخادم لحذف الحساب'));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      await remoteDataSource.logout();
    } catch (_) {}
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await localDataSource.clearCache();
    apiConsumer.clearToken();
    await _clearStaleSessionData();
    return const Right(null);
  }

  @override
  Future<void> handleSessionExpired() async {
    await localDataSource.clearCache();
    apiConsumer.clearToken();
    await _clearStaleSessionData();
  }

  @override
  Future<Either<Failure, UserEntity?>> getCachedUser() async {
    try {
      final user = await localDataSource.getCachedUser();
      if (user != null && user.token != null && user.token!.isNotEmpty) {
        apiConsumer.setToken(user.token!);
      }
      return Right(user);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> saveGuestUser() async {
    try {
      await _clearStaleSessionData();
      await localDataSource.clearToken();
      apiConsumer.clearToken();
      const guest = UserModel(
        id: 0,
        name: 'ضيف كريم',
        email: 'guest@wird.app',
      );
      await localDataSource.cacheUser(guest);
      return const Right(guest);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
