import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/api_consumer.dart';
import '../network/dio_consumer.dart';
import '../services/offline_sync_service.dart';
import '../theme/theme_cubit.dart';
import '../localization/locale_cubit.dart';

// Auth
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';

// Khatmah
import '../../features/khatmah/data/datasources/khatmah_local_data_source.dart';
import '../../features/khatmah/data/datasources/khatmah_remote_data_source.dart';
import '../../features/khatmah/data/repositories/khatmah_repository_impl.dart';
import '../../features/khatmah/domain/repositories/khatmah_repository.dart';
import '../../features/khatmah/domain/usecases/create_khatmah_usecase.dart';
import '../../features/khatmah/domain/usecases/delete_khatmah_usecase.dart';
import '../../features/khatmah/domain/usecases/get_all_khatmahs_usecase.dart';
import '../../features/khatmah/domain/usecases/get_current_khatmah_usecase.dart';
import '../../features/khatmah/domain/usecases/log_khatmah_progress_usecase.dart';
import '../../features/khatmah/domain/usecases/set_active_khatmah_usecase.dart';
import '../../features/khatmah/presentation/cubit/khatmah_cubit.dart';

// Hifz
import '../../features/hifz/data/datasources/hifz_local_data_source.dart';
import '../../features/hifz/data/datasources/hifz_remote_data_source.dart';
import '../../features/hifz/data/repositories/hifz_repository_impl.dart';
import '../../features/hifz/domain/repositories/hifz_repository.dart';
import '../../features/hifz/domain/usecases/hifz_usecases.dart';
import '../../features/hifz/presentation/cubit/hifz_cubit.dart';

// Wirds
import '../../features/wird_manager/data/datasources/wird_local_data_source.dart';
import '../../features/wird_manager/data/datasources/wird_remote_data_source.dart';
import '../../features/wird_manager/data/repositories/wird_repository_impl.dart';
import '../../features/wird_manager/domain/repositories/wird_repository.dart';
import '../../features/wird_manager/domain/usecases/wird_usecases.dart';
import '../../features/wird_manager/presentation/cubit/wird_cubit.dart';

// Prayer Times
import '../../features/prayer_times/data/services/prayer_times_service.dart';
import '../../features/prayer_times/presentation/cubit/prayer_times_cubit.dart';

// Protection
import '../../features/protection/data/datasources/protection_local_data_source.dart';
import '../../features/protection/data/datasources/protection_native_data_source.dart';
import '../../features/protection/data/datasources/protection_remote_data_source.dart';
import '../../features/protection/data/repositories/protection_repository_impl.dart';
import '../../features/protection/domain/repositories/protection_repository.dart';
import '../../features/protection/domain/usecases/protection_usecases.dart';
import '../../features/protection/presentation/cubit/protection_cubit.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {
  //! Features - Auth
  sl.registerFactory(
    () => AuthCubit(
      loginUseCase: sl(),
      registerUseCase: sl(),
      googleLoginUseCase: sl(),
      logoutUseCase: sl(),
      getCachedUserUseCase: sl(),
      authRepository: sl(),
    ),
  );
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => GoogleLoginUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => GetCachedUserUseCase(sl()));
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      apiConsumer: sl(),
      wirdLocalDataSource: sl(),
      offlineSyncService: sl(),
    ),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(apiConsumer: sl()),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sharedPreferences: sl()),
  );

  //! Features - Khatmah
  sl.registerFactory(
    () => KhatmahCubit(
      getCurrentKhatmahUseCase: sl(),
      getAllKhatmahsUseCase: sl(),
      createKhatmahUseCase: sl(),
      logKhatmahProgressUseCase: sl(),
      setActiveKhatmahUseCase: sl(),
      deleteKhatmahUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetCurrentKhatmahUseCase(sl()));
  sl.registerLazySingleton(() => GetAllKhatmahsUseCase(sl()));
  sl.registerLazySingleton(() => CreateKhatmahUseCase(sl()));
  sl.registerLazySingleton(() => LogKhatmahProgressUseCase(sl()));
  sl.registerLazySingleton(() => SetActiveKhatmahUseCase(sl()));
  sl.registerLazySingleton(() => DeleteKhatmahUseCase(sl()));
  sl.registerLazySingleton<KhatmahRepository>(
    () => KhatmahRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      offlineSyncService: sl(),
    ),
  );
  sl.registerLazySingleton<KhatmahRemoteDataSource>(
    () => KhatmahRemoteDataSourceImpl(apiConsumer: sl()),
  );
  sl.registerLazySingleton<KhatmahLocalDataSource>(
    () => KhatmahLocalDataSourceImpl(sharedPreferences: sl()),
  );

  //! Features - Hifz
  sl.registerFactory(
    () => HifzCubit(
      getCurrentHifzPlanUseCase: sl(),
      getAllHifzPlansUseCase: sl(),
      createHifzPlanUseCase: sl(),
      recordHifzSessionUseCase: sl(),
      activateHifzPlanUseCase: sl(),
      deleteHifzPlanUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetCurrentHifzPlanUseCase(sl()));
  sl.registerLazySingleton(() => GetAllHifzPlansUseCase(sl()));
  sl.registerLazySingleton(() => CreateHifzPlanUseCase(sl()));
  sl.registerLazySingleton(() => RecordHifzSessionUseCase(sl()));
  sl.registerLazySingleton(() => ActivateHifzPlanUseCase(sl()));
  sl.registerLazySingleton(() => DeleteHifzPlanUseCase(sl()));
  sl.registerLazySingleton<HifzRepository>(
    () => HifzRepositoryImpl(remoteDataSource: sl(), localDataSource: sl()),
  );
  sl.registerLazySingleton<HifzRemoteDataSource>(
    () => HifzRemoteDataSourceImpl(apiConsumer: sl()),
  );
  sl.registerLazySingleton<HifzLocalDataSource>(
    () => HifzLocalDataSourceImpl(sharedPreferences: sl()),
  );

  //! Features - Wirds
  sl.registerFactory(
    () => WirdCubit(
      getWirdsUseCase: sl(),
      createWirdUseCase: sl(),
      updateWirdUseCase: sl(),
      toggleWirdCompleteUseCase: sl(),
      logWirdProgressUseCase: sl(),
      setPendingPledgeUseCase: sl(),
      deleteWirdUseCase: sl(),
      clearAllWirdsUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetWirdsUseCase(sl()));
  sl.registerLazySingleton(() => CreateWirdUseCase(sl()));
  sl.registerLazySingleton(() => UpdateWirdUseCase(sl()));
  sl.registerLazySingleton(() => ToggleWirdCompleteUseCase(sl()));
  sl.registerLazySingleton(() => LogWirdProgressUseCase(sl()));
  sl.registerLazySingleton(() => SetPendingPledgeUseCase(sl()));
  sl.registerLazySingleton(() => DeleteWirdUseCase(sl()));
  sl.registerLazySingleton(() => ClearAllWirdsUseCase(sl()));
  sl.registerLazySingleton<WirdRepository>(
    () => WirdRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      offlineSyncService: sl(),
    ),
  );
  sl.registerLazySingleton<WirdRemoteDataSource>(
    () => WirdRemoteDataSourceImpl(apiConsumer: sl()),
  );
  sl.registerLazySingleton<WirdLocalDataSource>(
    () => WirdLocalDataSourceImpl(sharedPreferences: sl()),
  );

  //! Features - Prayer Times
  sl.registerFactory(() => PrayerTimesCubit(service: sl()));
  sl.registerLazySingleton(
    () => PrayerTimesService(
      prefs: sl(),
      dio: Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 20),
        ),
      ),
      apiConsumer: sl(),
    ),
  );

  //! Features - Protection
  sl.registerFactory(
    () => ProtectionCubit(
      getSettingsUseCase: sl(),
      saveSettingsUseCase: sl(),
      getInstalledAppsUseCase: sl(),
      updateBlockedAppsUseCase: sl(),
      getStatsUseCase: sl(),
      recordWebBlockUseCase: sl(),
      recordAppBlockUseCase: sl(),
      recordSpiritualVictoryUseCase: sl(),
      checkPermissionsUseCase: sl(),
      startVpnUseCase: sl(),
      stopVpnUseCase: sl(),
      startAppMonitoringUseCase: sl(),
      stopAppMonitoringUseCase: sl(),
      triggerTestReminderUseCase: sl(),
      requestVpnPermissionUseCase: sl(),
      requestMicrophonePermissionUseCase: sl(),
      openAccessibilitySettingsUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetProtectionSettingsUseCase(sl()));
  sl.registerLazySingleton(() => SaveProtectionSettingsUseCase(sl()));
  sl.registerLazySingleton(() => GetInstalledAppsUseCase(sl()));
  sl.registerLazySingleton(() => GetBlockedAppsUseCase(sl()));
  sl.registerLazySingleton(() => UpdateBlockedAppsUseCase(sl()));
  sl.registerLazySingleton(() => GetProtectionStatsUseCase(sl()));
  sl.registerLazySingleton(() => RecordWebBlockUseCase(sl()));
  sl.registerLazySingleton(() => RecordAppBlockUseCase(sl()));
  sl.registerLazySingleton(() => RecordSpiritualVictoryUseCase(sl()));
  sl.registerLazySingleton(() => CheckProtectionPermissionsUseCase(sl()));
  sl.registerLazySingleton(() => StartVpnProtectionUseCase(sl()));
  sl.registerLazySingleton(() => StopVpnProtectionUseCase(sl()));
  sl.registerLazySingleton(() => StartAppMonitoringUseCase(sl()));
  sl.registerLazySingleton(() => StopAppMonitoringUseCase(sl()));
  sl.registerLazySingleton(() => TriggerTestReminderUseCase(sl()));
  sl.registerLazySingleton(() => RequestVpnPermissionUseCase(sl()));
  sl.registerLazySingleton(() => RequestMicrophonePermissionUseCase(sl()));
  sl.registerLazySingleton(() => OpenAccessibilitySettingsUseCase(sl()));
  sl.registerLazySingleton<ProtectionRepository>(
    () => ProtectionRepositoryImpl(
      localDataSource: sl(),
      nativeDataSource: sl(),
      remoteDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<ProtectionRemoteDataSource>(
    () => ProtectionRemoteDataSourceImpl(apiConsumer: sl()),
  );
  sl.registerLazySingleton<ProtectionLocalDataSource>(
    () => ProtectionLocalDataSourceImpl(sharedPreferences: sl()),
  );
  sl.registerLazySingleton<ProtectionNativeDataSource>(
    () => ProtectionNativeDataSourceImpl(),
  );

  //! External
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => sharedPreferences);
  final dio = Dio();
  sl.registerLazySingleton(() => dio);

  //! Core
  final apiConsumer = DioConsumer(client: dio);
  apiConsumer.onTokenRefreshed = (newToken) async {
    try {
      final authLocal = sl<AuthLocalDataSource>();
      await authLocal.saveToken(newToken);
      final user = await authLocal.getCachedUser();
      if (user != null) {
        await authLocal.cacheUser(user.copyWith(token: newToken));
      }
    } catch (_) {}
  };
  apiConsumer.onUnauthorized = () {
    sl<AuthRepository>().handleSessionExpired();
  };
  final savedToken = await sl<AuthLocalDataSource>().getSavedToken();
  if (savedToken != null && savedToken.isNotEmpty) {
    apiConsumer.setToken(savedToken);
  }
  sl.registerLazySingleton<ApiConsumer>(() => apiConsumer);
  sl.registerLazySingleton(
    () => OfflineSyncService(
      apiConsumer: sl(),
      sharedPreferences: sl(),
    ),
  );
  sl.registerFactory(() => ThemeCubit(sharedPreferences: sl()));
  sl.registerFactory(() => LocaleCubit(sharedPreferences: sl()));
}
