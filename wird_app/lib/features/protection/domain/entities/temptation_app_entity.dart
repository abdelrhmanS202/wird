import 'package:equatable/equatable.dart';

class TemptationAppEntity extends Equatable {
  final String packageName;
  final String appName;
  final List<String> associatedDomains;
  final List<String> associatedKeywords;
  final bool isBlocked;

  const TemptationAppEntity({
    required this.packageName,
    required this.appName,
    this.associatedDomains = const [],
    this.associatedKeywords = const [],
    this.isBlocked = true,
  });

  TemptationAppEntity copyWith({
    String? packageName,
    String? appName,
    List<String>? associatedDomains,
    List<String>? associatedKeywords,
    bool? isBlocked,
  }) {
    return TemptationAppEntity(
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      associatedDomains: associatedDomains ?? this.associatedDomains,
      associatedKeywords: associatedKeywords ?? this.associatedKeywords,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }

  @override
  List<Object?> get props => [
        packageName,
        appName,
        associatedDomains,
        associatedKeywords,
        isBlocked,
      ];
}
