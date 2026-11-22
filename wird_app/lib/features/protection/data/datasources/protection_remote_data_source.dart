import '../../../../core/network/api_consumer.dart';
import '../models/protection_settings_model.dart';

abstract class ProtectionRemoteDataSource {
  Future<ProtectionSettingsModel> getSettings();
  Future<ProtectionSettingsModel> updateSettings(ProtectionSettingsModel settings);
  Future<ProtectionSettingsModel> syncProtection(ProtectionSettingsModel settings);
}

class ProtectionRemoteDataSourceImpl implements ProtectionRemoteDataSource {
  final ApiConsumer apiConsumer;

  ProtectionRemoteDataSourceImpl({required this.apiConsumer});

  @override
  Future<ProtectionSettingsModel> getSettings() async {
    final response = await apiConsumer.get('/protection/settings');
    final data = response['data'] as Map<String, dynamic>;
    return ProtectionSettingsModel.fromJson(data);
  }

  @override
  Future<ProtectionSettingsModel> updateSettings(ProtectionSettingsModel settings) async {
    final response = await apiConsumer.put(
      '/protection/settings',
      body: settings.toJson(),
    );
    final data = response['data'] as Map<String, dynamic>;
    return ProtectionSettingsModel.fromJson(data);
  }

  @override
  Future<ProtectionSettingsModel> syncProtection(ProtectionSettingsModel settings) async {
    final response = await apiConsumer.post(
      '/protection/sync',
      body: {
        'settings': settings.toJson(),
      },
    );
    final data = response['data'] as Map<String, dynamic>;
    return ProtectionSettingsModel.fromJson(data);
  }
}
