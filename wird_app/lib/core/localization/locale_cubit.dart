import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleCubit extends Cubit<Locale> {
  final SharedPreferences sharedPreferences;
  static const String localePrefKey = 'APP_LOCALE_CODE';

  LocaleCubit({required this.sharedPreferences}) : super(const Locale('ar')) {
    _loadLocale();
  }

  void _loadLocale() {
    final code = sharedPreferences.getString(localePrefKey);
    if (code != null && (code == 'en' || code == 'ar')) {
      emit(Locale(code));
    } else {
      emit(const Locale('ar')); // Default is Arabic
    }
  }

  Future<void> changeLocale(String languageCode) async {
    if (languageCode == 'ar' || languageCode == 'en') {
      emit(Locale(languageCode));
      await sharedPreferences.setString(localePrefKey, languageCode);
    }
  }

  bool get isArabic => state.languageCode == 'ar';
}
