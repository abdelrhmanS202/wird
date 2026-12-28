import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final int id;
  final String name;
  final String email;
  final bool isSuperAdmin;
  final String locale;
  final String timezone;
  final String themeMode;
  final bool notificationsEnabled;
  final bool soundEnabled;
  final String? token;

  const UserEntity({
    required this.id,
    required this.name,
    required this.email,
    this.isSuperAdmin = false,
    this.locale = 'ar',
    this.timezone = 'Africa/Cairo',
    this.themeMode = 'light',
    this.notificationsEnabled = true,
    this.soundEnabled = true,
    this.token,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        isSuperAdmin,
        locale,
        timezone,
        themeMode,
        notificationsEnabled,
        soundEnabled,
        token,
      ];
}
