import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../errors/exceptions.dart';
import '../network/api_consumer.dart';

/// Robust Offline-First Sync Service.
/// Manages pending changes (created wirds, reading logs, khatmah advances, spiritual audits)
/// and seamlessly pushes batches to the backend `/sync` endpoint once connectivity is restored.
class OfflineSyncService {
  final ApiConsumer apiConsumer;
  final SharedPreferences sharedPreferences;
  final Random _random = Random();
  int _opCounter = 0;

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
  static const String _keyDeadLetter = 'SYNC_DEAD_LETTER_QUEUE';
  static const String _opIdField = '_op_id';

  String _generateOpId([String prefix = 'op']) {
    final ts = DateTime.now().microsecondsSinceEpoch;
    final rand = _random.nextInt(1 << 20).toRadixString(16);
    return '${prefix}_${ts}_${++_opCounter}_$rand';
  }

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
      return iType != null && iTitle != null && iType == type && iTitle == title;
    });

    final entry = Map<String, dynamic>.from(wirdData);
    entry[_opIdField] = _generateOpId('cw');
    list.add(entry);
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
    await sharedPreferences.remove(_keyDeadLetter);
    await sharedPreferences.remove('SEBHA_DIRTY_SYNC');
  }

  Future<void> enqueueProtectionEvent({
    required String eventType,
    String? target,
    String category = 'research_site',
    bool wasBlocked = true,
    String? eventDate,
    String? clientEventId,
  }) async {
    final list = _getList(_keyProtectionEvents);
    final resolvedEventId = (clientEventId != null && clientEventId.isNotEmpty)
        ? clientEventId
        : _generateOpId('pe');
    list.add({
      _opIdField: _generateOpId('pe'),
      'client_event_id': resolvedEventId,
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
      _opIdField: _generateOpId('tl'),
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
      _opIdField: _generateOpId('wt'),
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
      _opIdField: _generateOpId('wl'),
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
    int? khatmahId,
    String? logDate,
    String? notes,
  }) async {
    final list = _getList(_keyKhatmahProgress);
    list.add({
      _opIdField: _generateOpId('kp'),
      'khatmah_id': ?khatmahId,
      'from_page': fromPage,
      'to_page': toPage,
      'log_date': logDate ?? _todayDateStr(),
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
    bool? sunnahCompleted,
    bool? charityCompleted,
    bool? familyCompleted,
    bool? forgivenessCompleted,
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
    if (sunnahCompleted != null) entry['sunnah_completed'] = sunnahCompleted;
    if (charityCompleted != null) entry['charity_completed'] = charityCompleted;
    if (familyCompleted != null) entry['family_completed'] = familyCompleted;
    if (forgivenessCompleted != null) entry['forgiveness_completed'] = forgivenessCompleted;
    if (wirdCompletionSource != null) entry['wird_completion_source'] = wirdCompletionSource;
    if (notes != null) entry['notes'] = notes;

    // Fresh op_id ensures mid-flight updates are never dropped by an in-flight sync completion
    entry[_opIdField] = _generateOpId('au');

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

  Future<bool>? _inFlightSync;

  /// Pushes all accumulated queues to the backend atomic `/sync` endpoint.
  /// Guarded by a single-flight lock so concurrent callers never duplicate POSTs,
  /// and removes only the exact `_op_id`s that were transmitted.
  Future<bool> syncPendingData() {
    if (!apiConsumer.hasToken) {
      return Future.value(false);
    }
    if (_inFlightSync != null) {
      return _inFlightSync!;
    }
    final future = _performSync();
    _inFlightSync = future;
    future.whenComplete(() {
      if (identical(_inFlightSync, future)) {
        _inFlightSync = null;
      }
    });
    return future;
  }

  Future<bool> _performSync() async {
    if (!apiConsumer.hasToken) {
      return false;
    }

    // Reload SharedPreferences so background Android Widget writes are visible
    try {
      await sharedPreferences.reload();
    } catch (_) {}

    final createdWirds = await _loadAndEnsureOpIds(_keyCreatedWirds, 'cw');
    final wirdLogs = await _loadAndEnsureOpIds(_keyWirdLogs, 'wl');
    final khatmahProgress = await _loadAndEnsureOpIds(_keyKhatmahProgress, 'kp');
    final audits = await _loadAndEnsureOpIds(_keyAudits, 'au');
    final tasbihLogs = await _loadAndEnsureOpIds(_keyTasbihLogs, 'tl');
    final wirdToggles = await _loadAndEnsureOpIds(_keyWirdToggles, 'wt');
    final protectionEvents = await _loadAndEnsureOpIds(_keyProtectionEvents, 'pe');

    final createdOpIds = _extractOpIds(createdWirds);
    final wirdLogsOpIds = _extractOpIds(wirdLogs);
    final khatmahOpIds = _extractOpIds(khatmahProgress);
    final auditsOpIds = _extractOpIds(audits);
    final tasbihOpIds = _extractOpIds(tasbihLogs);
    final togglesOpIds = _extractOpIds(wirdToggles);
    final protectionOpIds = _extractOpIds(protectionEvents);

    final tasbihPayloadList = _stripOpIds(tasbihLogs);

    // Include dirty widget tasbih count if modified from Home Screen Widget
    final bool sebhaDirty = sharedPreferences.getBool('SEBHA_DIRTY_SYNC') ?? false;
    final int? sebhaCountSnapshot =
        sebhaDirty ? (sharedPreferences.getInt('DAILY_TASBEEH_COUNT') ?? 0) : null;
    Map<String, dynamic>? sebhaItem;
    if (sebhaDirty) {
      final count = sebhaCountSnapshot ?? 0;
      final date = sharedPreferences.getString('DAILY_TASBEEH_DATE') ?? _todayDateStr();
      sebhaItem = {
        'log_date': date,
        'count': count,
        'target_count': 500,
        'source': 'widget',
      };
      tasbihPayloadList.removeWhere((item) => item['log_date'] == date);
      tasbihPayloadList.add(sebhaItem);
    }

    if (createdWirds.isEmpty &&
        wirdLogs.isEmpty &&
        khatmahProgress.isEmpty &&
        audits.isEmpty &&
        tasbihPayloadList.isEmpty &&
        wirdToggles.isEmpty &&
        protectionEvents.isEmpty) {
      return true; // Nothing to sync
    }

    final payload = <String, dynamic>{};
    if (createdWirds.isNotEmpty) payload['created_wirds'] = _stripOpIds(createdWirds);
    if (wirdLogs.isNotEmpty) payload['wird_logs'] = _stripOpIds(wirdLogs);
    if (khatmahProgress.isNotEmpty) payload['khatmah_progress'] = _stripOpIds(khatmahProgress);
    if (audits.isNotEmpty) payload['audits'] = _stripOpIds(audits);
    if (tasbihPayloadList.isNotEmpty) payload['tasbih_logs'] = tasbihPayloadList;
    if (wirdToggles.isNotEmpty) payload['wird_toggles'] = _stripOpIds(wirdToggles);
    if (protectionEvents.isNotEmpty) payload['protection_events'] = _stripOpIds(protectionEvents);

    try {
      final response = await apiConsumer.post(
        ApiEndpoints.offlineSync,
        body: payload,
      );

      if (response != null && (response['status'] == true || response['status'] == 'success')) {
        // Remove ONLY the exact transmitted _op_ids so concurrent mid-flight enqueues/updates survive
        await _removeByOpIds(_keyCreatedWirds, createdOpIds);
        await _removeByOpIds(_keyWirdLogs, wirdLogsOpIds);
        await _removeByOpIds(_keyKhatmahProgress, khatmahOpIds);
        await _removeByOpIds(_keyAudits, auditsOpIds);
        await _removeByOpIds(_keyTasbihLogs, tasbihOpIds);
        await _removeByOpIds(_keyWirdToggles, togglesOpIds);
        await _removeByOpIds(_keyProtectionEvents, protectionOpIds);

        if (sebhaDirty) {
          final currentSebhaCount = sharedPreferences.getInt('DAILY_TASBEEH_COUNT') ?? 0;
          if (currentSebhaCount == sebhaCountSnapshot) {
            await sharedPreferences.remove('SEBHA_DIRTY_SYNC');
          }
        }

        // Apply server client_id_map to any remaining queued references & cached wirds
        final rawMap = (response['data'] is Map ? response['data']['client_id_map'] : null) ??
            response['client_id_map'];
        if (rawMap is Map && rawMap.isNotEmpty) {
          await _applyClientIdMap(rawMap);
        }

        return true;
      }
    } on NetworkException {
      // Offline / transient network failure: safely retain queues for retry
    } on ServerException catch (e) {
      final code = e.statusCode;
      // On 400 / 422 validation errors, isolate by queue and item so valid items
      // in other queues are NEVER wiped due to a single bad item, and clear SEBHA_DIRTY_SYNC
      // if it itself was the offending entry.
      if (code == 400 || code == 422) {
        final anySucceeded = await _syncIsolatedFallback(
          createdWirds: createdWirds,
          wirdLogs: wirdLogs,
          khatmahProgress: khatmahProgress,
          audits: audits,
          tasbihLogs: tasbihLogs,
          wirdToggles: wirdToggles,
          protectionEvents: protectionEvents,
          sebhaDirty: sebhaDirty,
          sebhaCountSnapshot: sebhaCountSnapshot,
          sebhaItem: sebhaItem,
        );
        return anySucceeded;
      }
    } catch (_) {
      // Unexpected error: retain queues for next attempt
    }

    return false;
  }

  /// Sends each queue/item individually after a batch 400/422 so only genuinely
  /// malformed items are moved to dead-letter while all valid records sync.
  Future<bool> _syncIsolatedFallback({
    required List<Map<String, dynamic>> createdWirds,
    required List<Map<String, dynamic>> wirdLogs,
    required List<Map<String, dynamic>> khatmahProgress,
    required List<Map<String, dynamic>> audits,
    required List<Map<String, dynamic>> tasbihLogs,
    required List<Map<String, dynamic>> wirdToggles,
    required List<Map<String, dynamic>> protectionEvents,
    required bool sebhaDirty,
    required int? sebhaCountSnapshot,
    required Map<String, dynamic>? sebhaItem,
  }) async {
    bool anySucceeded = false;
    final sections = <({String field, String key, List<Map<String, dynamic>> items})>[
      (field: 'created_wirds', key: _keyCreatedWirds, items: createdWirds),
      (field: 'wird_logs', key: _keyWirdLogs, items: wirdLogs),
      (field: 'khatmah_progress', key: _keyKhatmahProgress, items: khatmahProgress),
      (field: 'audits', key: _keyAudits, items: audits),
      (field: 'tasbih_logs', key: _keyTasbihLogs, items: tasbihLogs),
      (field: 'wird_toggles', key: _keyWirdToggles, items: wirdToggles),
      (field: 'protection_events', key: _keyProtectionEvents, items: protectionEvents),
    ];

    for (final section in sections) {
      if (section.items.isEmpty) continue;
      for (final item in section.items) {
        final opId = item[_opIdField]?.toString();
        final stripped = Map<String, dynamic>.from(item)..remove(_opIdField);
        final singlePayload = {section.field: [stripped]};
        try {
          final res = await apiConsumer.post(ApiEndpoints.offlineSync, body: singlePayload);
          if (res != null && (res['status'] == true || res['status'] == 'success')) {
            anySucceeded = true;
            if (opId != null && opId.isNotEmpty) {
              await _removeByOpIds(section.key, {opId});
            }
            final rawMap = (res['data'] is Map ? res['data']['client_id_map'] : null) ??
                res['client_id_map'];
            if (rawMap is Map && rawMap.isNotEmpty) {
              await _applyClientIdMap(rawMap);
            }
          }
        } on NetworkException {
          return anySucceeded;
        } on ServerException catch (err) {
          if (err.statusCode == 400 || err.statusCode == 422) {
            await _quarantineDeadLetter(
              statusCode: err.statusCode!,
              message: err.message,
              payload: singlePayload,
            );
            if (opId != null && opId.isNotEmpty) {
              await _removeByOpIds(section.key, {opId});
            }
          } else {
            return anySucceeded;
          }
        } catch (_) {
          return anySucceeded;
        }
      }
    }

    if (sebhaDirty && sebhaItem != null) {
      final sebhaPayload = {'tasbih_logs': [sebhaItem]};
      try {
        final res = await apiConsumer.post(ApiEndpoints.offlineSync, body: sebhaPayload);
        if (res != null && (res['status'] == true || res['status'] == 'success')) {
          anySucceeded = true;
          final currentCount = sharedPreferences.getInt('DAILY_TASBEEH_COUNT') ?? 0;
          if (currentCount == sebhaCountSnapshot) {
            await sharedPreferences.remove('SEBHA_DIRTY_SYNC');
          }
        }
      } on ServerException catch (err) {
        if (err.statusCode == 400 || err.statusCode == 422) {
          await _quarantineDeadLetter(
            statusCode: err.statusCode!,
            message: err.message,
            payload: sebhaPayload,
          );
          // Prevent infinite retry loop on malformed widget tasbih entry
          await sharedPreferences.remove('SEBHA_DIRTY_SYNC');
        }
      } catch (_) {}
    }

    return anySucceeded;
  }

  Future<List<Map<String, dynamic>>> _loadAndEnsureOpIds(String key, String prefix) async {
    final list = _getList(key);
    bool modified = false;
    for (final item in list) {
      final existing = item[_opIdField]?.toString();
      if (existing == null || existing.isEmpty) {
        item[_opIdField] = _generateOpId(prefix);
        modified = true;
      }
    }
    if (modified) {
      await sharedPreferences.setString(key, jsonEncode(list));
    }
    return list;
  }

  Set<String> _extractOpIds(List<Map<String, dynamic>> items) {
    return items
        .map((e) => e[_opIdField]?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  List<Map<String, dynamic>> _stripOpIds(List<Map<String, dynamic>> items) {
    return items.map((e) {
      final copy = Map<String, dynamic>.from(e);
      copy.remove(_opIdField);
      return copy;
    }).toList();
  }

  Future<void> _removeByOpIds(String key, Set<String> opIds) async {
    if (opIds.isEmpty) return;
    final current = _getList(key);
    final remaining = current.where((item) {
      final id = item[_opIdField]?.toString();
      return id == null || !opIds.contains(id);
    }).toList();

    if (remaining.isEmpty) {
      await sharedPreferences.remove(key);
    } else {
      await sharedPreferences.setString(key, jsonEncode(remaining));
    }
  }

  Future<void> _quarantineDeadLetter({
    required int statusCode,
    String? message,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final existing = _getList(_keyDeadLetter);
      existing.add({
        'timestamp': DateTime.now().toIso8601String(),
        'status_code': statusCode,
        'message': message,
        'payload': payload,
      });
      // Cap dead-letter log to last 50 entries
      final trimmed = existing.length > 50 ? existing.sublist(existing.length - 50) : existing;
      await sharedPreferences.setString(_keyDeadLetter, jsonEncode(trimmed));
    } catch (_) {}
  }

  Future<void> _applyClientIdMap(Map<dynamic, dynamic> rawMap) async {
    final idMap = <String, int>{};
    rawMap.forEach((k, v) {
      final serverId = v is int ? v : int.tryParse(v.toString());
      if (serverId != null) {
        idMap[k.toString()] = serverId;
      }
    });
    if (idMap.isEmpty) return;

    // Remap any remaining queued wird_logs or wird_toggles referencing client_ids
    for (final key in [_keyWirdLogs, _keyWirdToggles]) {
      final list = _getList(key);
      bool changed = false;
      for (final item in list) {
        final wId = item['wird_id']?.toString();
        if (wId != null && idMap.containsKey(wId)) {
          item['wird_id'] = idMap[wId];
          changed = true;
        }
      }
      if (changed) {
        await sharedPreferences.setString(key, jsonEncode(list));
      }
    }

    // Remap cached wirds if any still hold temporary client IDs
    final cachedRaw = sharedPreferences.getString('CACHED_USER_WIRDS');
    if (cachedRaw != null && cachedRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedRaw);
        if (decoded is List) {
          bool changed = false;
          final updated = decoded.map((e) {
            if (e is Map) {
              final map = Map<String, dynamic>.from(e);
              final idKey = map['id']?.toString();
              final clientIdKey = map['client_id']?.toString();
              if (idKey != null && idMap.containsKey(idKey)) {
                map['id'] = idMap[idKey];
                changed = true;
              } else if (clientIdKey != null && idMap.containsKey(clientIdKey)) {
                map['id'] = idMap[clientIdKey];
                changed = true;
              }
              return map;
            }
            return e;
          }).toList();
          if (changed) {
            await sharedPreferences.setString('CACHED_USER_WIRDS', jsonEncode(updated));
          }
        }
      } catch (_) {}
    }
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
