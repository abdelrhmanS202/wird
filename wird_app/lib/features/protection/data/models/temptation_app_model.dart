import '../../domain/entities/temptation_app_entity.dart';

class TemptationAppModel extends TemptationAppEntity {
  const TemptationAppModel({
    required super.packageName,
    required super.appName,
    super.associatedDomains = const [],
    super.associatedKeywords = const [],
    super.isBlocked = true,
  });

  factory TemptationAppModel.fromJson(Map<String, dynamic> json) {
    return TemptationAppModel(
      packageName: json['packageName'] as String? ?? json['package_name'] as String? ?? '',
      appName: json['appName'] as String? ?? json['app_name'] as String? ?? '',
      associatedDomains: (json['associatedDomains'] as List<dynamic>? ??
              json['associated_domains'] as List<dynamic>? ??
              [])
          .map((e) => e.toString())
          .toList(),
      associatedKeywords: (json['associatedKeywords'] as List<dynamic>? ??
              json['associated_keywords'] as List<dynamic>? ??
              [])
          .map((e) => e.toString())
          .toList(),
      isBlocked: json['isBlocked'] as bool? ?? json['is_blocked'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'packageName': packageName,
      'appName': appName,
      'associatedDomains': associatedDomains,
      'associatedKeywords': associatedKeywords,
      'isBlocked': isBlocked,
    };
  }

  factory TemptationAppModel.fromEntity(TemptationAppEntity entity) {
    return TemptationAppModel(
      packageName: entity.packageName,
      appName: entity.appName,
      associatedDomains: entity.associatedDomains,
      associatedKeywords: entity.associatedKeywords,
      isBlocked: entity.isBlocked,
    );
  }
}
