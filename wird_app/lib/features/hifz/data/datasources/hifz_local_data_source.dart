import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hifz_plan_model.dart';

abstract class HifzLocalDataSource {
  Future<HifzPlanModel?> getCachedCurrentPlan();
  Future<void> cacheCurrentPlan(HifzPlanModel plan);
  Future<List<HifzPlanModel>> getCachedPlans();
  Future<void> cachePlans(List<HifzPlanModel> plans);
  Future<void> deleteCachedPlan(int planId);
}

class HifzLocalDataSourceImpl implements HifzLocalDataSource {
  final SharedPreferences sharedPreferences;
  static const String currentPlanKey = 'CACHED_CURRENT_HIFZ_PLAN';
  static const String allPlansKey = 'CACHED_ALL_HIFZ_PLANS';

  HifzLocalDataSourceImpl({required this.sharedPreferences});

  @override
  Future<HifzPlanModel?> getCachedCurrentPlan() async {
    final jsonStr = sharedPreferences.getString(currentPlanKey);
    if (jsonStr != null) {
      try {
        return HifzPlanModel.fromJson(jsonDecode(jsonStr));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Future<void> cacheCurrentPlan(HifzPlanModel plan) async {
    await sharedPreferences.setString(currentPlanKey, jsonEncode(plan.toJson()));
  }

  @override
  Future<List<HifzPlanModel>> getCachedPlans() async {
    final jsonStr = sharedPreferences.getString(allPlansKey);
    if (jsonStr != null) {
      try {
        final list = jsonDecode(jsonStr) as List;
        return list.map((e) => HifzPlanModel.fromJson(e)).toList();
      } catch (_) {
        return [];
      }
    }
    return [];
  }

  @override
  Future<void> cachePlans(List<HifzPlanModel> plans) async {
    final list = plans.map((e) => e.toJson()).toList();
    await sharedPreferences.setString(allPlansKey, jsonEncode(list));
  }

  @override
  Future<void> deleteCachedPlan(int planId) async {
    final plans = await getCachedPlans();
    final remaining = plans.where((p) => p.id != planId).toList();
    await cachePlans(remaining);

    final current = await getCachedCurrentPlan();
    if (current != null && current.id == planId) {
      if (remaining.isNotEmpty) {
        await cacheCurrentPlan(remaining.first);
      } else {
        await sharedPreferences.remove(currentPlanKey);
      }
    }
  }
}
