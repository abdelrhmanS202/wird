import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../network/api_consumer.dart';

/// Robust Offline-First Sync Service.
/// Manages pending changes (created wirds, reading logs, khatmah advances, spiritual audits)
/// and seamlessly pushes batches to the backend `/sync` endpoint once connectivity is restored.
class OfflineSyncService {
  final ApiConsumer apiConsumer;
  final SharedPreferences sharedPreferences;

  OfflineSyncService({
    required this.apiConsumer,
    required this.sharedPreferences,
  });

  static const String _keyCreatedWirds = 'SYNC_QUEUE_CREATED_WIRDS';
  static const String _keyWirdLogs = 'SYNC_QUEUE_WIRD_LOGS';
  static const String _keyKhatmahProgress = 'SYNC_QUEUE_KHATMAH_PROGRESS';
  static const String _keyAudits = 'SYNC_QUEUE_AUDITS';
  static const String _keyTasbihLogs = 'SYNC_QUEUE_TASBIH_LOGS';
  static const String _keyWirdToggles = 'SYNC_QUEUE_WIRD_TOGGLES';
  static const String _keyProtectionEvents = 'SYNC_QUEUE_PROTECTION_EVENTS';

  // --------------------------------------------------------------------------
  // Enqueue Operations
  // --------------------------------------------------------------------------

  Future<void> enqueueCreatedWird(Map<String, dynamic> wirdData) async {
    final list = _getList(_keyCreatedWirds);
    final type = wirdData['type']?.toString().toLowerCase().trim();
    final title = wirdData['title']?.toString().toLowerCase().trim();
    final clientId = wirdData['client_id'];

    list.removeWhere((item) {
      if (clientId != null && item['client_id'] == clientId) return true;
      final iType = item['type']?.toString().toLowerCase().trim();
      final iTitle = item['title']?.toString().toLowerCase().trim();
      if (['quran', 'adhkar', 'hadith', 'sleep', 'reading'].contains(type) && iType == type) {
        return true;
      }
      return iTitle != null && iTitle == title;
    });

    list.add(wirdData);
    await sharedPreferences.setString(_keyCreatedWirds, jsonEncode(list));
  }

  Future<void> clearAllQueues() async {
    await sharedPreferences.remove(_keyCreatedWirds);
    await sharedPreferences.remove(_keyWirdLogs);
    await sharedPreferences.remove(_keyKhatmahProgress);
    await sharedPreferences.remove(_keyAudits);
    await sharedPreferences.remove(_keyTasbihLogs);
    await sharedPreferences.remove(_keyWirdToggles);
    await sharedPreferences.remove(_keyProtectionEvents);
    await sharedPreferences.remove('SEBHA_DIRTY_SYNC');
  }

  Future<void> enqueueProtectionEvent({
    required String eventType,
    String? target,
    String category = 'research_site',
    bool wasBlocked = true,
    String? eventDate,
  }) async {
    final list = _getList(_keyProtectionEvents);
    list.add({
      'event_type': eventType,
      'target': target,
      'category': category,
      'was_blocked': wasBlocked,
      'event_date': eventDate ?? _todayDateStr(),
    });
    await sharedPreferences.setString(_keyProtectionEvents, jsonEncode(list));
  }

  Future<void> enqueueTasbihLog({
    required int count,
    String? logDate,
    int targetCount = 500,
    String source = 'app',
  }) async {
    final date = logDate ?? _todayDateStr();
    final list = _getList(_keyTasbihLogs);
    list.removeWhere((item) => item['log_date'] == date);
    list.add({
      'log_date': date,
      'count': count,
      'target_count': targetCount,
      'source': source,
    });
    await sharedPreferences.setString(_keyTasbihLogs, jsonEncode(list));
  }

  Future<void> enqueueWirdToggle({
    required int wirdId,
    required bool completed,
    String? logDate,
  }) async {
    final date = logDate ?? _todayDateStr();
    final list = _getList(_keyWirdToggles);
    list.removeWhere((item) => item['wird_id'] == wirdId && item['log_date'] == date);
    list.add({
      'wird_id': wirdId,
      'completed': completed,
      'log_date': date,
    });
    await sharedPreferences.setString(_keyWirdToggles, jsonEncode(list));
  }

  Future<void> enqueueWirdLog({
    required dynamic wirdId,
    required int fromPage,
    required int toPage,
    String? logDate,
    String? readingMode,
    String? notes,
  }) async {
    final list = _getList(_keyWirdLogs);
    list.add({
      'wird_id': wirdId,
      'from_page': fromPage,
      'to_page': toPage,
      'log_date': logDate ?? _todayDateStr(),
      'reading_mode': readingMode ?? 'in_app',
      'notes': notes,
    });
    await sharedPreferences.setString(_keyWirdLogs, jsonEncode(list));
  }

  Future<void> enqueueKhatmahProgress({
    required int fromPage,
    required int toPage,
    String? notes,
  }) async {
    final list = _getList(_keyKhatmahProgress);
    list.add({
      'from_page': fromPage,
      'to_page': toPage,
      'notes': notes,
    });
    await sharedPreferences.setString(_keyKhatmahProgress, jsonEncode(list));
  }

  Future<void> enqueueAudit({
    required String auditDate,
    bool? prayersCompleted,
    bool? wirdCompleted,
    bool? dhikrCompleted,
    bool? sabahAdhkarCompleted,
    bool? masaaAdhkarCompleted,
    bool? gazeCompleted,
    bool? witrCompleted,
    String? wirdCompletionSource,
    String? notes,
  }) async {
    final list = _getList(_keyAudits);
    final existingIdx = list.indexWhere((item) => item['audit_date'] == auditDate);
    final Map<String, dynamic> entry = existingIdx >= 0
        ? Map<String, dynamic>.from(list[existingIdx])
        : {'audit_date': auditDate};

    if (prayersCompleted != null) entry['prayers_completed'] = prayersCompleted;
    if (wirdCompleted != null) entry['wird_completed'] = wirdCompleted;
    if (dhikrCompleted != null) entry['dhikr_completed'] = dhikrCompleted;
    if (sabahAdhkarCompleted != null) entry['sabah_adhkar_completed'] = sabahAdhkarCompleted;
    if (masaaAdhkarCompleted != null) entry['masaa_adhkar_completed'] = masaaAdhkarCompleted;
    if (gazeCompleted != null) entry['gaze_completed'] = gazeCompleted;
    if (witrCompleted != null) entry['witr_completed'] = witrCompleted;
    if (wirdCompletionSource != null) entry['wird_completion_source'] = wirdCompletionSource;
    if (notes != null) entry['notes'] = notes;

    if (existingIdx >= 0) {
      list[existingIdx] = entry;
    } else {
      list.add(entry);
    }
    await sharedPreferences.setString(_keyAudits, jsonEncode(list));
  }

  // --------------------------------------------------------------------------
  // Inspection & Synchronization
  // --------------------------------------------------------------------------

  bool hasPendingSync() {
    return _getList(_keyCreatedWirds).isNotEmpty ||
        _getList(_keyWirdLogs).isNotEmpty ||
        _getList(_keyKhatmahProgress).isNotEmpty ||
        _getList(_keyAudits).isNotEmpty ||
        _getList(_keyTasbihLogs).isNotEmpty ||
        _getList(_keyWirdToggles).isNotEmpty ||
        _getList(_keyProtectionEvents).isNotEmpty ||
        (sharedPreferences.getBool('SEBHA_DIRTY_SYNC') ?? false);
  }

  /// Pushes all accumulated queues to the backend atomic `/sync` endpoint.
  Future<bool> syncPendingData() async {
    // Reload SharedPreferences so background Android Widget writes are visible
    try {
      await sharedPreferences.reload();
    } catch (_) {}

    final createdWirds = _getList(_keyCreatedWirds);
    final wirdLogs = _getList(_keyWirdLogs);
    final khatmahProgress = _getList(_keyKhatmahProgress);
    final audits = _getList(_keyAudits);
    final tasbihLogs = _getList(_keyTasbihLogs);
    final wirdToggles = _getList(_keyWirdToggles);
    final protectionEvents = _getList(_keyProtectionEvents);

    // Include dirty widget tasbih count if modified from Home Screen Widget
    final bool sebhaDirty = sharedPreferences.getBool('SEBHA_DIRTY_SYNC') ?? false;
    if (sebhaDirty) {
      final count = sharedPreferences.getInt('DAILY_TASBEEH_COUNT') ?? 0;
      final date = sharedPreferences.getString('DAILY_TASBEEH_DATE') ?? _todayDateStr();
      tasbihLogs.removeWhere((item) => item['log_date'] == date);
      tasbihLogs.add({
        'log_date': date,
        'count': count,
        'target_count': 500,
        'source': 'widget',
      });
    }

    if (createdWirds.isEmpty &&
        wirdLogs.isEmpty &&
        khatmahProgress.isEmpty &&
        audits.isEmpty &&
        tasbihLogs.isEmpty &&
        wirdToggles.isEmpty &&
        protectionEvents.isEmpty) {
      return true; // Nothing to sync
    }

    final payload = <String, dynamic>{};
    if (createdWirds.isNotEmpty) payload['created_wirds'] = createdWirds;
    if (wirdLogs.isNotEmpty) payload['wird_logs'] = wirdLogs;
    if (khatmahProgress.isNotEmpty) payload['khatmah_progress'] = khatmahProgress;
    if (audits.isNotEmpty) payload['audits'] = audits;
    if (tasbihLogs.isNotEmpty) payload['tasbih_logs'] = tasbihLogs;
    if (wirdToggles.isNotEmpty) payload['wird_toggles'] = wirdToggles;
    if (protectionEvents.isNotEmpty) payload['protection_events'] = protectionEvents;

    try {
      final response = await apiConsumer.post(
        ApiEndpoints.offlineSync,
        body: payload,
      );

      if (response != null && (response['status'] == true || response['status'] == 'success')) {
        // Clear all synced queues atomically
        await sharedPreferences.remove(_keyCreatedWirds);
        await sharedPreferences.remove(_keyWirdLogs);
        await sharedPreferences.remove(_keyKhatmahProgress);
        await sharedPreferences.remove(_keyAudits);
        await sharedPreferences.remove(_keyTasbihLogs);
        await sharedPreferences.remove(_keyWirdToggles);
        await sharedPreferences.remove(_keyProtectionEvents);
        await sharedPreferences.remove('SEBHA_DIRTY_SYNC');
        return true;
      }
    } catch (_) {
      // Network failure or temporary server issue: queues safely retained for next attempt
    }

    return false;
  }

  // --------------------------------------------------------------------------
  // Helpers
  // --------------------------------------------------------------------------

  List<Map<String, dynamic>> _getList(String key) {
    final str = sharedPreferences.getString(key);
    if (str == null || str.isEmpty) return [];
    try {
      final decoded = jsonDecode(str);
      if (decoded is List) {
        return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (_) {}
    return [];
  }

  String _todayDateStr() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
