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
    bool? gazeCompleted,
    bool? witrCompleted,
    String? wirdCompletionSource,
    String? notes,
  }) async {
    final list = _getList(_keyAudits);
    // Replace existing audit queue for same date if present
    list.removeWhere((item) => item['audit_date'] == auditDate);
    list.add({
      'audit_date': auditDate,
      'prayers_completed': ?prayersCompleted,
      'wird_completed': ?wirdCompleted,
      'dhikr_completed': ?dhikrCompleted,
      'gaze_completed': ?gazeCompleted,
      'witr_completed': ?witrCompleted,
      'wird_completion_source': ?wirdCompletionSource,
      'notes': ?notes,
    });
    await sharedPreferences.setString(_keyAudits, jsonEncode(list));
  }

  // --------------------------------------------------------------------------
  // Inspection & Synchronization
  // --------------------------------------------------------------------------

  bool hasPendingSync() {
    return _getList(_keyCreatedWirds).isNotEmpty ||
        _getList(_keyWirdLogs).isNotEmpty ||
        _getList(_keyKhatmahProgress).isNotEmpty ||
        _getList(_keyAudits).isNotEmpty;
  }

  /// Pushes all accumulated queues to the backend atomic `/sync` endpoint.
  Future<bool> syncPendingData() async {
    final createdWirds = _getList(_keyCreatedWirds);
    final wirdLogs = _getList(_keyWirdLogs);
    final khatmahProgress = _getList(_keyKhatmahProgress);
    final audits = _getList(_keyAudits);

    if (createdWirds.isEmpty && wirdLogs.isEmpty && khatmahProgress.isEmpty && audits.isEmpty) {
      return true; // Nothing to sync
    }

    final payload = <String, dynamic>{};
    if (createdWirds.isNotEmpty) payload['created_wirds'] = createdWirds;
    if (wirdLogs.isNotEmpty) payload['wird_logs'] = wirdLogs;
    if (khatmahProgress.isNotEmpty) payload['khatmah_progress'] = khatmahProgress;
    if (audits.isNotEmpty) payload['audits'] = audits;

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
