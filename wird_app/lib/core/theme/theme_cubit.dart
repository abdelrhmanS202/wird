import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  final SharedPreferences sharedPreferences;
  static const String themePrefKey = 'APP_THEME_MODE';

  ThemeCubit({required this.sharedPreferences}) : super(ThemeMode.light) {
    _loadTheme();
  }

  void _loadTheme() {
    final saved = sharedPreferences.getString(themePrefKey);
    if (saved == 'dark') {
      emit(ThemeMode.dark);
    } else if (saved == 'system') {
      emit(ThemeMode.system);
    } else {
      // Default to Light Theme
      emit(ThemeMode.light);
    }
  }

  void toggleTheme() {
    if (state == ThemeMode.dark) {
      setTheme(ThemeMode.light);
    } else {
      setTheme(ThemeMode.dark);
    }
  }

  Future<void> setTheme(ThemeMode mode) async {
    emit(mode);
    String str = 'system';
    if (mode == ThemeMode.dark) str = 'dark';
    if (mode == ThemeMode.light) str = 'light';
    await sharedPreferences.setString(themePrefKey, str);
  }
}
