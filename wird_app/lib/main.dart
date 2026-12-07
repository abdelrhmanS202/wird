import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/di/injection_container.dart' as di;
import 'core/localization/app_localizations.dart';
import 'core/localization/locale_cubit.dart';
import 'core/theme/theme_cubit.dart';
import 'core/theme/theme_manager.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/khatmah/presentation/cubit/khatmah_cubit.dart';
import 'features/hifz/presentation/cubit/hifz_cubit.dart';
import 'features/prayer_times/presentation/cubit/prayer_times_cubit.dart';
import 'features/prayer_times/services/notification_service.dart';
import 'features/splash/screens/splash_screen.dart';
import 'features/quran/data/datasources/quran_data_source.dart';
import 'features/wird_manager/presentation/cubit/wird_cubit.dart';
import 'features/protection/presentation/cubit/protection_cubit.dart';
import 'core/services/wird_widget_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.initServiceLocator();
  await NotificationService.instance.init();
  await WirdWidgetService.initialize();
  WirdWidgetService.updateWidgetData();
  QuranDataSource.loadQuranData();
  runApp(const WirdApp());
}

class WirdApp extends StatelessWidget {
  const WirdApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => di.sl<ThemeCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<LocaleCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<AuthCubit>()..checkAuthStatus(),
        ),
        BlocProvider(
          create: (_) => di.sl<KhatmahCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<HifzCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<WirdCubit>(),
        ),
        BlocProvider(
          create: (_) => di.sl<PrayerTimesCubit>()..loadPrayerTimes(),
        ),
        BlocProvider(
          create: (_) => di.sl<ProtectionCubit>(),
        ),
      ],
      child: BlocListener<AuthCubit, AuthState>(
        listenWhen: (prev, curr) => curr is Authenticated && prev is! Authenticated,
        listener: (context, state) {
          context.read<PrayerTimesCubit>().syncFromBackendAndReload();
        },
        child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return ScreenUtilInit(
                designSize: const Size(390, 844),
                minTextAdapt: true,
                splitScreenMode: true,
                builder: (context, child) {
                  return MaterialApp(
                    title: 'وِرد',
                    debugShowCheckedModeBanner: false,
                    theme: ThemeManager.lightTheme,
                    darkTheme: ThemeManager.darkTheme,
                    themeMode: themeMode, // Default is ThemeMode.system
                    locale: locale,
                    supportedLocales: const [
                      Locale('ar'),
                      Locale('en'),
                    ],
                    localizationsDelegates: const [
                      AppLocalizationsDelegate(),
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    builder: (context, child) {
                      return Directionality(
                        textDirection: locale.languageCode == 'ar'
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        child: child!,
                      );
                    },
                    home: const SplashScreen(),
                  );
                },
              );
            },
          );
        },
        ),
      ),
    );
  }
}
