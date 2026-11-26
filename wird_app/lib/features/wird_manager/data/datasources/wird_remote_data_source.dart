import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/api_consumer.dart';
import '../models/wird_model.dart';

abstract class WirdRemoteDataSource {
  Future<List<WirdModel>> getWirds();
  Future<WirdModel> createWird(Map<String, dynamic> body);
  Future<WirdModel> updateWird(int wirdId, Map<String, dynamic> body);
  Future<bool> toggleComplete(int wirdId);
  Future<Map<String, dynamic>> logProgress(int wirdId, Map<String, dynamic> body);
  Future<void> setPendingPledge(int wirdId, bool pending);
  Future<void> deleteWird(int wirdId);
  Future<void> deleteAllWirds();
}

class WirdRemoteDataSourceImpl implements WirdRemoteDataSource {
  final ApiConsumer apiConsumer;

  WirdRemoteDataSourceImpl({required this.apiConsumer});

  @override
  Future<List<WirdModel>> getWirds() async {
    final response = await apiConsumer.get(ApiEndpoints.wirds);
    final list = response['data'] as List<dynamic>;
    return list.map((e) => WirdModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<WirdModel> createWird(Map<String, dynamic> body) async {
    final response = await apiConsumer.post(ApiEndpoints.wirds, body: body);
    return WirdModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<WirdModel> updateWird(int wirdId, Map<String, dynamic> body) async {
    final response = await apiConsumer.put('/wirds/$wirdId', body: body);
    return WirdModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<bool> toggleComplete(int wirdId) async {
    final response = await apiConsumer.post('/wirds/$wirdId/toggle-complete');
    return response['is_completed_today'] as bool? ?? true;
  }

  @override
  Future<Map<String, dynamic>> logProgress(int wirdId, Map<String, dynamic> body) async {
    final response = await apiConsumer.post('/wirds/$wirdId/progress', body: body);
    return response;
  }

  @override
  Future<void> setPendingPledge(int wirdId, bool pending) async {
    await apiConsumer.post('/wirds/$wirdId/pending-pledge', body: {'pending': pending});
  }

  @override
  Future<void> deleteWird(int wirdId) async {
    await apiConsumer.delete('/wirds/$wirdId');
  }

  @override
  Future<void> deleteAllWirds() async {
    await apiConsumer.delete('/wirds');
  }
}
