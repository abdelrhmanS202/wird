import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wird_app/core/constants/api_endpoints.dart';
import 'package:wird_app/core/errors/exceptions.dart';
import 'package:wird_app/core/errors/failures.dart';
import 'package:wird_app/core/network/api_consumer.dart';
import 'package:wird_app/core/network/dio_consumer.dart';
import 'package:wird_app/core/services/general_dhikr_service.dart';
import 'package:wird_app/core/services/hadith_treasures_service.dart';
import 'package:wird_app/core/services/offline_sync_service.dart';
import 'package:wird_app/core/services/sunnah_reminders_service.dart';
import 'package:wird_app/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:wird_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:wird_app/features/auth/data/models/user_model.dart';
import 'package:wird_app/features/auth/data/repositories/auth_repository_impl.dart';

class _CapturingHttpAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'status': true}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _FakeApiConsumer implements ApiConsumer {
  int postCount = 0;
  dynamic lastPostBody;
  String? _token;
  final Completer<void>? gate;
  Object? errorToThrow;
  Map<String, dynamic> postResponse;

  _FakeApiConsumer({
    this.gate,
    String? initialToken = 'valid-test-token',
    this.errorToThrow,
    Map<String, dynamic>? postResponse,
  })  : _token = initialToken,
        postResponse = postResponse ?? {'status': true};

  @override
  bool get hasToken => _token != null && _token!.isNotEmpty;

  @override
  void setToken(String token) {
    _token = token;
  }

  @override
  void clearToken() {
    _token = null;
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    postCount++;
    lastPostBody = body;
    if (gate != null) {
      await gate!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return postResponse;
  }

  @override
  Future<dynamic> postMultipart(
    String path, {
    required FormData formData,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async =>
      {'status': true};

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async =>
      {};

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async =>
      {};

  @override
  Future<dynamic> delete(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async =>
      {};
}

class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  UserModel? profileResponse;
  Object? profileError;

  @override
  Future<UserModel> updateProfile({
    required String name,
    required String email,
    String? currentPassword,
  }) async {
    if (profileError != null) throw profileError!;
    return profileResponse ?? UserModel(id: 7, name: name, email: email);
  }

  @override
  Future<UserModel> updateSettings({
    String? locale,
    String? timezone,
    String? themeMode,
    bool? notificationsEnabled,
    bool? soundEnabled,
  }) async {
    return const UserModel(id: 7, name: 'أحمد', email: 'ahmed@example.com');
  }

  @override
  Future<void> deleteAccount({String? currentPassword}) async {}

  @override
  Future<UserModel> googleLogin({
    required String name,
    required String email,
    String? idToken,
  }) async =>
      UserModel(id: 7, name: name, email: email, token: 'google-token');

  @override
  Future<UserModel> login({required String email, required String password}) async =>
      UserModel(id: 7, name: 'أحمد', email: email, token: 'login-token');

  @override
  Future<void> logout() async {}

  @override
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      UserModel(id: 7, name: name, email: email, token: 'register-token');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('Security & Offline Sync Audit Regression Tests', () {
    test('DioConsumer sends Bearer token only to backend host and strips it for third-party hosts', () async {
      final adapter = _CapturingHttpAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final consumer = DioConsumer(client: dio);
      expect(consumer.hasToken, isFalse);

      consumer.setToken('super-secret-sanctum-token');
      expect(consumer.hasToken, isTrue);

      // 1. Request to our backend endpoint -> MUST include Authorization header
      await consumer.get(ApiEndpoints.wirds);
      expect(
        adapter.lastOptions?.headers['Authorization'],
        equals('Bearer super-secret-sanctum-token'),
      );

      // 2. Request to external third-party host -> MUST NOT include Authorization header
      await dio.get('https://api.aladhan.com/v1/timingsByCity?city=Cairo&country=Egypt');
      expect(
        adapter.lastOptions?.headers.containsKey('Authorization'),
        isFalse,
      );

      consumer.clearToken();
      expect(consumer.hasToken, isFalse);
    });

    test('AuthLocalDataSourceImpl stores user and token securely without plaintext SharedPreferences leakage', () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final dataSource = AuthLocalDataSourceImpl(
        sharedPreferences: prefs,
        secureStorage: const FlutterSecureStorage(),
      );

      const user = UserModel(
        id: 42,
        name: 'أحمد',
        email: 'ahmed@example.com',
        token: 'plaintext-secret-token-must-not-persist',
      );

      await dataSource.cacheUser(user);

      // Neither token nor user PII should be stored in plaintext SharedPreferences
      expect(prefs.getString('CACHED_AUTH_USER'), isNull);
      expect(prefs.getString('AUTH_TOKEN'), isNull);

      final cached = await dataSource.getCachedUser();
      expect(cached, isNotNull);
      expect(cached!.email, equals('ahmed@example.com'));
      expect(cached.token, equals('plaintext-secret-token-must-not-persist'));

      final savedToken = await dataSource.getSavedToken();
      expect(savedToken, equals('plaintext-secret-token-must-not-persist'));
    });

    test('OfflineSyncService enforces single-flight lock and preserves mid-flight enqueued items', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final gate = Completer<void>();
      final fakeApi = _FakeApiConsumer(gate: gate);
      final syncService = OfflineSyncService(
        apiConsumer: fakeApi,
        sharedPreferences: prefs,
      );

      // Enqueue initial item
      await syncService.enqueueWirdLog(
        wirdId: 1,
        fromPage: 1,
        toPage: 5,
      );

      // Start two concurrent syncs -> only ONE POST should be sent
      final f1 = syncService.syncPendingData();
      final f2 = syncService.syncPendingData();

      // Wait a microtask so f1 reaches fakeApi.post()
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(fakeApi.postCount, equals(1));

      // Verify _op_id is stripped from outbound payload
      final sentLogs = (fakeApi.lastPostBody as Map)['wird_logs'] as List;
      expect((sentLogs.first as Map).containsKey('_op_id'), isFalse);

      // Enqueue a SECOND item while first sync is still in flight
      await syncService.enqueueWirdLog(
        wirdId: 1,
        fromPage: 6,
        toPage: 10,
      );

      // Complete the in-flight sync
      gate.complete();
      final results = await Future.wait([f1, f2]);
      expect(results, equals([true, true]));
      expect(fakeApi.postCount, equals(1));

      // First item must be consumed, second (mid-flight) item MUST still be queued!
      final remainingRaw = prefs.getString('SYNC_QUEUE_WIRD_LOGS');
      expect(remainingRaw, isNotNull);
      final remaining = jsonDecode(remainingRaw!) as List;
      expect(remaining.length, equals(1));
      expect((remaining.first as Map)['from_page'], equals(6));
      expect((remaining.first as Map)['to_page'], equals(10));
    });

    test('OfflineSyncService preserves mid-flight merged audit updates via fresh _op_id', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final gate = Completer<void>();
      final fakeApi = _FakeApiConsumer(gate: gate);
      final syncService = OfflineSyncService(
        apiConsumer: fakeApi,
        sharedPreferences: prefs,
      );

      await syncService.enqueueAudit(
        auditDate: '2026-12-27',
        prayersCompleted: true,
      );

      final syncFuture = syncService.syncPendingData();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // User toggles another audit item on the same date while sync is in flight
      await syncService.enqueueAudit(
        auditDate: '2026-12-27',
        sunnahCompleted: true,
        charityCompleted: true,
        familyCompleted: true,
        forgivenessCompleted: true,
      );

      gate.complete();
      expect(await syncFuture, isTrue);

      // Updated audit MUST remain queued because its _op_id changed mid-flight
      final remainingRaw = prefs.getString('SYNC_QUEUE_AUDITS');
      expect(remainingRaw, isNotNull);
      final remaining = jsonDecode(remainingRaw!) as List;
      expect(remaining.length, equals(1));
      final entry = remaining.first as Map;
      expect(entry['sunnah_completed'], isTrue);
      expect(entry['charity_completed'], isTrue);
      expect(entry['family_completed'], isTrue);
      expect(entry['forgiveness_completed'], isTrue);
    });

    test('OfflineSyncService skips sync and preserves queues when unauthenticated (guest)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final fakeApi = _FakeApiConsumer(initialToken: null);
      final syncService = OfflineSyncService(
        apiConsumer: fakeApi,
        sharedPreferences: prefs,
      );

      await syncService.enqueueKhatmahProgress(fromPage: 1, toPage: 4, khatmahId: 3);
      final ok = await syncService.syncPendingData();

      expect(ok, isFalse);
      expect(fakeApi.postCount, equals(0));
      expect(syncService.hasPendingSync(), isTrue);
    });

    test('OfflineSyncService preserves queues on 500, 429, 401, and null statusCode ServerException', () async {
      for (final statusCode in [500, 503, 429, 401, null]) {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final fakeApi = _FakeApiConsumer(
          errorToThrow: ServerException('transient error', statusCode: statusCode),
        );
        final syncService = OfflineSyncService(
          apiConsumer: fakeApi,
          sharedPreferences: prefs,
        );

        await syncService.enqueueWirdLog(wirdId: 10, fromPage: 1, toPage: 3);
        await syncService.enqueueProtectionEvent(eventType: 'web_block', target: 'bad.example');

        final result = await syncService.syncPendingData();
        expect(result, isFalse, reason: 'Expected false for statusCode=$statusCode');
        expect(
          syncService.hasPendingSync(),
          isTrue,
          reason: 'Queue must NOT be cleared on statusCode=$statusCode',
        );
        expect(prefs.getString('SYNC_QUEUE_WIRD_LOGS'), isNotNull);
        expect(prefs.getString('SYNC_QUEUE_PROTECTION_EVENTS'), isNotNull);
      }
    });

    test('OfflineSyncService quarantines 422 bad payload to dead-letter while preserving concurrent enqueues', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final gate = Completer<void>();
      final fakeApi = _FakeApiConsumer(
        gate: gate,
        errorToThrow: const ServerException('Validation failed', statusCode: 422),
      );
      final syncService = OfflineSyncService(
        apiConsumer: fakeApi,
        sharedPreferences: prefs,
      );

      await syncService.enqueueWirdLog(wirdId: 99, fromPage: 1, toPage: 2);
      final syncFuture = syncService.syncPendingData();
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // Enqueue another item mid-flight
      await syncService.enqueueWirdLog(wirdId: 100, fromPage: 3, toPage: 4);

      gate.complete();
      expect(await syncFuture, isFalse);

      // Poison-pill item quarantined to dead letter
      final deadLetterRaw = prefs.getString('SYNC_DEAD_LETTER_QUEUE');
      expect(deadLetterRaw, isNotNull);
      final deadLetters = jsonDecode(deadLetterRaw!) as List;
      expect(deadLetters.length, equals(1));
      expect((deadLetters.first as Map)['status_code'], equals(422));

      // Concurrent item MUST still be in the active queue!
      final remainingRaw = prefs.getString('SYNC_QUEUE_WIRD_LOGS');
      expect(remainingRaw, isNotNull);
      final remaining = jsonDecode(remainingRaw!) as List;
      expect(remaining.length, equals(1));
      expect((remaining.first as Map)['wird_id'], equals(100));
    });

    test('AuthRepositoryImpl.saveGuestUser clears stored token and ApiConsumer token', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final local = AuthLocalDataSourceImpl(
        sharedPreferences: prefs,
        secureStorage: const FlutterSecureStorage(),
      );
      final remote = _FakeAuthRemoteDataSource();
      final api = _FakeApiConsumer(initialToken: 'previous-user-token');
      final repo = AuthRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
        apiConsumer: api,
      );

      await local.saveToken('previous-user-token');
      expect(await local.getSavedToken(), equals('previous-user-token'));
      expect(api.hasToken, isTrue);

      final result = await repo.saveGuestUser();
      expect(result.isRight(), isTrue);
      expect(await local.getSavedToken(), isNull);
      expect(api.hasToken, isFalse);

      final cachedGuest = await local.getCachedUser();
      expect(cachedGuest?.id, equals(0));
      expect(cachedGuest?.token, isNull);
    });

    test('AuthRepositoryImpl.updateProfile preserves token and propagates ServerException', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final local = AuthLocalDataSourceImpl(
        sharedPreferences: prefs,
        secureStorage: const FlutterSecureStorage(),
      );
      final remote = _FakeAuthRemoteDataSource();
      final api = _FakeApiConsumer(initialToken: 'kept-sanctum-token');
      final repo = AuthRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
        apiConsumer: api,
      );

      await local.cacheUser(const UserModel(
        id: 7,
        name: 'أحمد',
        email: 'ahmed@example.com',
        token: 'kept-sanctum-token',
      ));

      // 1. Successful profile update (backend returns user without token) -> token MUST be preserved!
      remote.profileResponse = const UserModel(
        id: 7,
        name: 'أحمد المعدل',
        email: 'ahmed.new@example.com',
        token: null,
      );
      final okResult = await repo.updateProfile(
        name: 'أحمد المعدل',
        email: 'ahmed.new@example.com',
      );
      expect(okResult.isRight(), isTrue);
      okResult.fold(
        (_) => fail('Expected Right'),
        (user) {
          expect(user.name, equals('أحمد المعدل'));
          expect(user.token, equals('kept-sanctum-token'));
        },
      );

      // 2. Server validation error (e.g., 422 duplicate email) -> MUST NOT fall back locally!
      remote.profileError = const ServerException('البريد مستخدم بالفعل', statusCode: 422);
      final errResult = await repo.updateProfile(
        name: 'أحمد',
        email: 'taken@example.com',
      );
      expect(errResult.isLeft(), isTrue);
      errResult.fold(
        (failure) {
          expect(failure, isA<ServerFailure>());
          expect(failure.message, equals('البريد مستخدم بالفعل'));
        },
        (_) => fail('Expected Left(ServerFailure)'),
      );
    });

    test('GeneralDhikrService, HadithTreasuresService, and SunnahRemindersService sync when DioConsumer hasToken is true', () async {
      SharedPreferences.setMockInitialValues({});
      final adapter = _CapturingHttpAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final consumer = DioConsumer(client: dio);

      // Without token: none of the 3 services should hit the backend
      await GeneralDhikrService.instance.save(const GeneralDhikrConfig(enabled: true), apiConsumer: consumer);
      await HadithTreasuresService.instance.save(const HadithTreasuresConfig(dailyEnabled: true), apiConsumer: consumer);
      await SunnahRemindersService.instance.save(const SunnahRemindersConfig(kahfFridayEnabled: true), apiConsumer: consumer);
      expect(adapter.requests, isEmpty);

      // With token set via setToken() (not in client.options.headers): ALL 3 MUST sync!
      consumer.setToken('live-user-token');
      expect(consumer.hasToken, isTrue);

      await GeneralDhikrService.instance.save(const GeneralDhikrConfig(enabled: true), apiConsumer: consumer);
      await HadithTreasuresService.instance.save(const HadithTreasuresConfig(dailyEnabled: true), apiConsumer: consumer);
      await SunnahRemindersService.instance.save(const SunnahRemindersConfig(kahfFridayEnabled: true), apiConsumer: consumer);

      expect(adapter.requests.length, equals(3));
      for (final req in adapter.requests) {
        expect(req.path, equals(ApiEndpoints.prayerSettings));
        expect(req.method, equals('PUT'));
        expect(req.headers['Authorization'], equals('Bearer live-user-token'));
      }
    });
  });
}
