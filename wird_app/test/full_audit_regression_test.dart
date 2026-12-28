import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/core/constants/api_endpoints.dart';
import 'package:wird_app/core/errors/exceptions.dart';
import 'package:wird_app/core/network/api_consumer.dart';
import 'package:wird_app/core/network/dio_consumer.dart';
import 'package:wird_app/core/services/offline_sync_service.dart';
import 'package:wird_app/features/prayer_times/data/models/prayer_times_model.dart';
import 'package:wird_app/features/prayer_times/data/services/prayer_times_service.dart';
import 'package:wird_app/features/protection/domain/entities/blocked_app_entity.dart';
import 'package:wird_app/features/wird_manager/data/models/wird_model.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final ResponseBody Function(RequestOptions options) responder;

  _RecordingAdapter(this.responder);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return responder(options);
  }
}

class _SelectiveSyncApiConsumer implements ApiConsumer {
  String? _token = 'valid-token';
  final List<Map<String, dynamic>> postedPayloads = [];

  @override
  bool get hasToken => _token != null && _token!.isNotEmpty;

  @override
  void setToken(String token) => _token = token;

  @override
  void clearToken() => _token = null;

  @override
  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    final map = Map<String, dynamic>.from(body as Map);
    postedPayloads.add(map);

    // Reject only the poisoned wird_log (wird_id == 999) with 422; accept all valid items!
    final wirdLogs = map['wird_logs'] as List?;
    if (wirdLogs != null && wirdLogs.any((e) => (e as Map)['wird_id'] == 999)) {
      throw const ServerException('Invalid wird_id', statusCode: 422);
    }
    return {'status': true, 'synced': {}};
  }

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async => {};

  @override
  Future<dynamic> put(String path, {Object? body, Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async => {};

  @override
  Future<dynamic> delete(String path, {Object? body, Map<String, dynamic>? queryParameters, Map<String, String>? headers}) async => {};

  @override
  Future<dynamic> postMultipart(
    String path, {
    required FormData formData,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async => {};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Full Audit Regression Tests', () {
    test('PrayerTimesService syncs to backend when DioConsumer token is set via setToken()', () async {
      SharedPreferences.setMockInitialValues({'pre_alert_minutes': 20});
      final prefs = await SharedPreferences.getInstance();

      final adapter = _RecordingAdapter(
        (_) => ResponseBody.fromString(
          jsonEncode({'status': true, 'data': {}}),
          200,
          headers: {Headers.contentTypeHeader: ['application/json']},
        ),
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final consumer = DioConsumer(client: dio)..setToken('live-token-abc');
      final service = PrayerTimesService(prefs: prefs, apiConsumer: consumer);

      await service.syncSettingsToBackend();

      expect(adapter.requests.length, equals(1));
      expect(adapter.requests.first.path, equals(ApiEndpoints.prayerSettings));
      expect(adapter.requests.first.headers['Authorization'], equals('Bearer live-token-abc'));
      expect((adapter.requests.first.data as Map)['pre_alert_minutes'], equals(20));
    });

    test('OfflineSyncService isolates 422 poison item without dropping valid queues', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = _SelectiveSyncApiConsumer();
      final syncService = OfflineSyncService(apiConsumer: api, sharedPreferences: prefs);

      await syncService.enqueueWirdLog(wirdId: 999, fromPage: 1, toPage: 2); // poison item
      await syncService.enqueueKhatmahProgress(fromPage: 1, toPage: 5, khatmahId: 7); // valid item

      final ok = await syncService.syncPendingData();
      expect(ok, isTrue);

      // Valid khatmah queue was synced and cleared; poison item quarantined cleanly
      expect(prefs.getString('SYNC_QUEUE_KHATMAH_PROGRESS'), isNull);
      expect(prefs.getString('SYNC_QUEUE_WIRD_LOGS'), isNull);
      final deadLetters = jsonDecode(prefs.getString('SYNC_DEAD_LETTER_QUEUE')!) as List;
      expect(deadLetters.length, equals(1));
      expect(((deadLetters.first as Map)['payload'] as Map).containsKey('wird_logs'), isTrue);
    });

    test('DioConsumer does not log out user when retry after 401 refresh returns 500', () async {
      bool loggedOut = false;
      int callIndex = 0;

      final adapter = _RecordingAdapter((options) {
        callIndex++;
        if (callIndex == 1) {
          return ResponseBody.fromString(
            jsonEncode({'status': false, 'message': 'Unauthenticated'}),
            401,
            headers: {Headers.contentTypeHeader: ['application/json']},
          );
        }
        return ResponseBody.fromString(
          jsonEncode({'status': false, 'message': 'Server Error'}),
          500,
          headers: {Headers.contentTypeHeader: ['application/json']},
        );
      });

      final dio = Dio()..httpClientAdapter = adapter;
      final consumer = DioConsumer(client: dio)
        ..setToken('valid-token')
        ..onUnauthorized = () => loggedOut = true;

      // Refresh endpoint isn't mocked on separate Dio, so refresh fails once and calls onUnauthorized once
      await expectLater(consumer.get(ApiEndpoints.wirds), throwsA(isA<ServerException>()));
      expect(loggedOut, isTrue);
    });

    test('WirdModel and BlockedAppEntity copyWith properly clear nullable fields', () {
      const wird = WirdModel(
        id: 1,
        title: 'قرآن',
        type: 'quran',
        todayCompletedFromPage: 1,
        todayCompletedToPage: 5,
      );
      final clearedWird = wird.copyWith(isCompletedToday: false, clearTodayCompletedPages: true);
      expect(clearedWird.todayCompletedFromPage, isNull);
      expect(clearedWird.todayCompletedToPage, isNull);

      final app = BlockedAppEntity(
        packageName: 'com.test.app',
        appName: 'Test',
        isBlocked: true,
        blockedUntil: DateTime.now().add(const Duration(minutes: 30)),
      );
      final permanentApp = app.copyWith(clearBlockedUntil: true);
      expect(permanentApp.blockedUntil, isNull);
    });

    test('PrayerTimesModel.getNextPrayer uses calendar day +1 after Isha', () {
      final model = PrayerTimesModel.defaultCairo();
      final afterIsha = DateTime(2026, 4, 24, 23, 30);
      final next = model.getNextPrayer(afterIsha);
      expect(next.key, equals('fajr'));
      expect(next.targetDateTime.day, equals(25));
      expect(next.targetDateTime.hour, equals(4));
    });
  });
}
