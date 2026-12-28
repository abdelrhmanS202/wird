import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.name,
    required super.email,
    super.isSuperAdmin = false,
    super.locale = 'ar',
    super.timezone = 'Africa/Cairo',
    super.themeMode = 'light',
    super.notificationsEnabled = true,
    super.soundEnabled = true,
    super.token,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, {String? token}) {
    return UserModel(
      id: json['id'] as int? ?? 1,
      name: json['name'] as String? ?? 'مستخدم وِرْد',
      email: json['email'] as String? ?? '',
      isSuperAdmin: json['is_super_admin'] as bool? ?? false,
      locale: json['locale'] as String? ?? 'ar',
      timezone: json['timezone'] as String? ?? 'Africa/Cairo',
      themeMode: json['theme_mode'] as String? ?? 'light',
      notificationsEnabled: json['notifications_enabled'] as bool? ?? true,
      soundEnabled: json['sound_enabled'] as bool? ?? true,
      token: token ?? json['token'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'is_super_admin': isSuperAdmin,
      'locale': locale,
      'timezone': timezone,
      'theme_mode': themeMode,
      'notifications_enabled': notificationsEnabled,
      'sound_enabled': soundEnabled,
      'token': token,
    };
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    bool? isSuperAdmin,
    String? locale,
    String? timezone,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
    String? token,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      isSuperAdmin: isSuperAdmin ?? this.isSuperAdmin,
      locale: locale ?? this.locale,
      timezone: timezone ?? this.timezone,
      themeMode: themeMode ?? this.themeMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      token: token ?? this.token,
    );
  }
}
