import 'dart:typed_data';
import 'package:equatable/equatable.dart';

class BlockedAppEntity extends Equatable {
  final String packageName;
  final String appName;
  final Uint8List? iconBytes;
  final bool isBlocked;
  final bool blockInternetOnly;
  final bool blockLaunch;
  final String category;
  final DateTime? blockedUntil;

  const BlockedAppEntity({
    required this.packageName,
    required this.appName,
    this.iconBytes,
    this.isBlocked = false,
    this.blockInternetOnly = false,
    this.blockLaunch = true,
    this.category = 'other',
    this.blockedUntil,
  });

  bool get isTemporarilyBlocked {
    if (blockedUntil == null) return false;
    return DateTime.now().isBefore(blockedUntil!);
  }

  BlockedAppEntity copyWith({
    String? packageName,
    String? appName,
    Uint8List? iconBytes,
    bool? isBlocked,
    bool? blockInternetOnly,
    bool? blockLaunch,
    String? category,
    DateTime? blockedUntil,
    bool clearBlockedUntil = false,
  }) {
    return BlockedAppEntity(
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      iconBytes: iconBytes ?? this.iconBytes,
      isBlocked: isBlocked ?? this.isBlocked,
      blockInternetOnly: blockInternetOnly ?? this.blockInternetOnly,
      blockLaunch: blockLaunch ?? this.blockLaunch,
      category: category ?? this.category,
      blockedUntil: clearBlockedUntil ? null : (blockedUntil ?? this.blockedUntil),
    );
  }

  @override
  List<Object?> get props => [
        packageName,
        appName,
        isBlocked,
        blockInternetOnly,
        blockLaunch,
        category,
        blockedUntil,
      ];
}
