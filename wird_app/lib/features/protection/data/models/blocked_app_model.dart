import 'dart:convert';
import 'dart:typed_data';
import '../../domain/entities/blocked_app_entity.dart';

class BlockedAppModel extends BlockedAppEntity {
  const BlockedAppModel({
    required super.packageName,
    required super.appName,
    super.iconBytes,
    super.isBlocked,
    super.blockInternetOnly,
    super.blockLaunch,
    super.category,
    super.blockedUntil,
  });

  factory BlockedAppModel.fromJson(Map<String, dynamic> json) {
    Uint8List? icon;
    if (json['iconBase64'] != null && (json['iconBase64'] as String).isNotEmpty) {
      try {
        icon = base64Decode(json['iconBase64'] as String);
      } catch (_) {}
    }

    DateTime? until;
    if (json['blockedUntil'] != null) {
      try {
        until = DateTime.parse(json['blockedUntil'] as String);
      } catch (_) {}
    }

    return BlockedAppModel(
      packageName: json['packageName'] as String? ?? '',
      appName: json['appName'] as String? ?? '',
      iconBytes: icon,
      isBlocked: json['isBlocked'] as bool? ?? false,
      blockInternetOnly: json['blockInternetOnly'] as bool? ?? false,
      blockLaunch: json['blockLaunch'] as bool? ?? true,
      category: json['category'] as String? ?? 'other',
      blockedUntil: until,
    );
  }

  Map<String, dynamic> toJson({bool includeIcon = false}) {
    return {
      'packageName': packageName,
      'appName': appName,
      'isBlocked': isBlocked,
      'blockInternetOnly': blockInternetOnly,
      'blockLaunch': blockLaunch,
      'category': category,
      'blockedUntil': blockedUntil?.toIso8601String(),
      if (includeIcon && iconBytes != null) 'iconBase64': base64Encode(iconBytes!),
    };
  }

  factory BlockedAppModel.fromEntity(BlockedAppEntity entity) {
    return BlockedAppModel(
      packageName: entity.packageName,
      appName: entity.appName,
      iconBytes: entity.iconBytes,
      isBlocked: entity.isBlocked,
      blockInternetOnly: entity.blockInternetOnly,
      blockLaunch: entity.blockLaunch,
      category: entity.category,
      blockedUntil: entity.blockedUntil,
    );
  }
}
