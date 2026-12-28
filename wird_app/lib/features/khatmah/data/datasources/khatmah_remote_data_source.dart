import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_consumer.dart';
import '../models/khatmah_model.dart';

abstract class KhatmahRemoteDataSource {
  Future<KhatmahModel> getCurrentKhatmah();
  Future<List<KhatmahModel>> getAllKhatmahs();
  Future<KhatmahModel> createKhatmah({
    required int targetDays,
    required int startPage,
    String? title,
  });
  Future<KhatmahModel> setActiveKhatmah(int id);
  Future<void> deleteKhatmah(int id);
  Future<KhatmahModel> logKhatmahProgress({
    required int fromPage,
    required int toPage,
    String? notes,
    int? khatmahId,
    String? logDate,
  });
}

class KhatmahRemoteDataSourceImpl implements KhatmahRemoteDataSource {
  final ApiConsumer apiConsumer;

  KhatmahRemoteDataSourceImpl({required this.apiConsumer});

  @override
  Future<KhatmahModel> getCurrentKhatmah() async {
    final response = await apiConsumer.get(ApiEndpoints.currentKhatmah);
    return KhatmahModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<List<KhatmahModel>> getAllKhatmahs() async {
    final response = await apiConsumer.get(ApiEndpoints.khatmahs);
    final data = response['data'] as List<dynamic>;
    return data.map((e) => KhatmahModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<KhatmahModel> createKhatmah({
    required int targetDays,
    required int startPage,
    String? title,
  }) async {
    final response = await apiConsumer.post(
      ApiEndpoints.khatmahs,
      body: {
        'target_days': targetDays,
        'start_page': startPage,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      },
    );
    return KhatmahModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<KhatmahModel> setActiveKhatmah(int id) async {
    final response = await apiConsumer.post('${ApiEndpoints.khatmahs}/$id/activate');
    return KhatmahModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteKhatmah(int id) async {
    await apiConsumer.delete('${ApiEndpoints.khatmahs}/$id');
  }

  @override
  Future<KhatmahModel> logKhatmahProgress({
    required int fromPage,
    required int toPage,
    String? notes,
    int? khatmahId,
    String? logDate,
  }) async {
    final response = await apiConsumer.post(
      ApiEndpoints.logKhatmahProgress,
      body: {
        'from_page': fromPage,
        'to_page': toPage,
        'notes': notes,
        'khatmah_id': ?khatmahId,
        'log_date': ?logDate,
      },
    );
    return KhatmahModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
