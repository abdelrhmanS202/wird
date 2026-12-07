import 'package:dartz/dartz.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/api_consumer.dart';
import '../../../../core/services/offline_sync_service.dart';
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

  Future<void> _clearStaleSessionData() async {
    try {
      await wirdLocalDataSource?.clearCachedWirds();
    } catch (_) {}
    try {
      await offlineSyncService?.clearAllQueues();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('wird_custom_configs_json');
      await prefs.remove('wird_custom_sound_path');
      await prefs.remove('wird_custom_sound_name');
      final keysToRemove = prefs.getKeys().where((k) =>
          k.startsWith('morning_adhkar_done_') ||
          k.startsWith('evening_adhkar_done_') ||
          k.startsWith('spiritual_audit_') ||
          k.startsWith('quran_completed_'));
      for (final k in keysToRemove.toList()) {
        await prefs.remove(k);
      }
      await NotificationService.instance.scheduleWirds([]);
    } catch (_) {}
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    try {
      await _clearStaleSessionData();
      final user = await remoteDataSource.login(email: email, password: password);
      if (user.token != null && user.token!.isNotEmpty) {
        await localDataSource.saveToken(user.token!);
        apiConsumer.setToken(user.token!);
      }
      await localDataSource.cacheUser(user);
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
      await _clearStaleSessionData();
      final user = await remoteDataSource.register(
        name: name,
        email: email,
        password: password,
      );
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
      await _clearStaleSessionData();
      final user = await remoteDataSource.googleLogin(
        name: name,
        email: email,
        idToken: idToken,
      );
      if (user.token != null && user.token!.isNotEmpty) {
        await localDataSource.saveToken(user.token!);
        apiConsumer.setToken(user.token!);
      }
      await localDataSource.cacheUser(user);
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
  }) async {
    try {
      final user = await remoteDataSource.updateProfile(name: name, email: email);
      await localDataSource.cacheUser(user);
      return Right(user);
    } catch (_) {
      final cached = await localDataSource.getCachedUser();
      final updated = (cached ?? const UserModel(id: 1, name: '', email: ''))
          .copyWith(name: name, email: email);
      await localDataSource.cacheUser(updated);
      return Right(updated);
    }
  }

  @override
  Future<Either<Failure, UserEntity>> updateSettings({
    String? locale,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    try {
      final user = await remoteDataSource.updateSettings(
        locale: locale,
        themeMode: themeMode,
        notificationsEnabled: notificationsEnabled,
        soundEnabled: soundEnabled,
      );
      await localDataSource.cacheUser(user);
      return Right(user);
    } catch (_) {
      final cached = await localDataSource.getCachedUser();
      final updated = (cached ?? const UserModel(id: 1, name: '', email: '')).copyWith(
        locale: locale,
        themeMode: themeMode,
        notificationsEnabled: notificationsEnabled,
        soundEnabled: soundEnabled,
      );
      await localDataSource.cacheUser(updated);
      return Right(updated);
    }
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    try {
      await remoteDataSource.deleteAccount();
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
    await localDataSource.clearCache();
    apiConsumer.clearToken();
    await _clearStaleSessionData();
    return const Right(null);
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
