import '../../../../core/network/api_consumer.dart';
import '../models/hifz_plan_model.dart';

abstract class HifzRemoteDataSource {
  Future<HifzPlanModel> getCurrentPlan();
  Future<List<HifzPlanModel>> getAllPlans();
  Future<HifzPlanModel> createPlan({
    String? title,
    required int surahNumber,
    required String surahName,
    required int startAyah,
    required int endAyah,
    int? targetRepeats,
    String? selectedSheikhId,
    bool? echoPauseEnabled,
    int? echoPauseSeconds,
  });
  Future<HifzPlanModel> recordSession({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  });
  Future<HifzPlanModel> activatePlan(int planId);
  Future<void> deletePlan(int planId);
}

class HifzRemoteDataSourceImpl implements HifzRemoteDataSource {
  final ApiConsumer apiConsumer;

  HifzRemoteDataSourceImpl({required this.apiConsumer});

  @override
  Future<HifzPlanModel> getCurrentPlan() async {
    final response = await apiConsumer.get('/hifz/current');
    return HifzPlanModel.fromJson(response['data']);
  }

  @override
  Future<List<HifzPlanModel>> getAllPlans() async {
    final response = await apiConsumer.get('/hifz/plans');
    final list = response['data'] as List;
    return list.map((e) => HifzPlanModel.fromJson(e)).toList();
  }

  @override
  Future<HifzPlanModel> createPlan({
    String? title,
    required int surahNumber,
    required String surahName,
    required int startAyah,
    required int endAyah,
    int? targetRepeats,
    String? selectedSheikhId,
    bool? echoPauseEnabled,
    int? echoPauseSeconds,
  }) async {
    final Map<String, dynamic> body = {
      'surah_number': surahNumber,
      'surah_name': surahName,
      'start_ayah': startAyah,
      'end_ayah': endAyah,
    };
    if (title != null) body['title'] = title;
    if (targetRepeats != null) body['target_repeats'] = targetRepeats;
    if (selectedSheikhId != null) body['selected_sheikh_id'] = selectedSheikhId;
    if (echoPauseEnabled != null) body['echo_pause_enabled'] = echoPauseEnabled;
    if (echoPauseSeconds != null) body['echo_pause_seconds'] = echoPauseSeconds;

    final response = await apiConsumer.post(
      '/hifz/plans',
      body: body,
    );
    return HifzPlanModel.fromJson(response['data']);
  }

  @override
  Future<HifzPlanModel> recordSession({
    required int planId,
    required String sessionType,
    int? repetitionsCompleted,
    int? durationSeconds,
    int? testScore,
  }) async {
    final Map<String, dynamic> body = {
      'hifz_plan_id': planId,
      'session_type': sessionType,
    };
    if (repetitionsCompleted != null) {
      body['repetitions_completed'] = repetitionsCompleted;
    }
    if (durationSeconds != null) body['duration_seconds'] = durationSeconds;
    if (testScore != null) body['test_score'] = testScore;

    final response = await apiConsumer.post(
      '/hifz/sessions',
      body: body,
    );
    return HifzPlanModel.fromJson(response['data']['plan']);
  }

  @override
  Future<HifzPlanModel> activatePlan(int planId) async {
    final response = await apiConsumer.post('/hifz/plans/$planId/activate');
    return HifzPlanModel.fromJson(response['data']);
  }

  @override
  Future<void> deletePlan(int planId) async {
    await apiConsumer.delete('/hifz/plans/$planId');
  }
}
