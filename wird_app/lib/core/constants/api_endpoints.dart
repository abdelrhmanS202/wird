import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiEndpoints {
  // Automatically detects Windows Desktop vs Android Emulator vs iOS
  static String get defaultBaseUrl {
    if (kIsWeb) return 'http://127.0.0.1:8000/api/v1';
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:8000/api/v1'; // Android emulator to PC localhost
      }
    } catch (_) {}
    return 'http://127.0.0.1:8000/api/v1'; // Windows, macOS, Linux, iOS simulator
  }

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String googleLogin = '/auth/google';
  static const String profile = '/auth/me';
  static const String logout = '/auth/logout';

  // Khatmah
  static const String khatmahs = '/khatmahs';
  static const String currentKhatmah = '/khatmahs/current';
  static const String logKhatmahProgress = '/khatmahs/progress';

  // Wirds
  static const String wirds = '/wirds';

  // Sync
  static const String offlineSync = '/sync';
}
