import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_endpoints.dart';
import '../errors/exceptions.dart';
import 'api_consumer.dart';

class DioConsumer implements ApiConsumer {
  final Dio client;
  Future<void> Function(String newToken)? onTokenRefreshed;
  void Function()? onUnauthorized;
  String? _authToken;
  Completer<String?>? _refreshCompleter;

  @override
  bool get hasToken => _authToken != null && _authToken!.isNotEmpty;

  static final String _backendHost = Uri.parse(ApiEndpoints.defaultBaseUrl).host;

  DioConsumer({required this.client}) {
    client.options
      ..baseUrl = ApiEndpoints.defaultBaseUrl
      ..responseType = ResponseType.json
      ..connectTimeout = const Duration(seconds: 15)
      ..receiveTimeout = const Duration(seconds: 20)
      ..headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Only attach Bearer Authorization to our own backend host (never leak to 3rd-party APIs)
          final targetHost = options.uri.host;
          if (_authToken != null &&
              _authToken!.isNotEmpty &&
              (targetHost.isEmpty || targetHost == _backendHost)) {
            options.headers['Authorization'] = 'Bearer $_authToken';
          } else if (targetHost.isNotEmpty && targetHost != _backendHost) {
            options.headers.remove('Authorization');
          }

          if (kDebugMode) {
            debugPrint('🌐 [HTTP] ${options.method} ${options.uri}');
            if (options.data != null) {
              debugPrint('📦 Payload: ${_redactSensitive(options.data)}');
            }
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            debugPrint('✅ [HTTP ${response.statusCode}] ${response.requestOptions.uri}');
          }
          return handler.next(response);
        },
        onError: (DioException error, handler) async {
          final statusCode = error.response?.statusCode;
          final requestOptions = error.requestOptions;
          final authHeader = requestOptions.headers['Authorization'];

          if (kDebugMode) {
            debugPrint('❌ [HTTP $statusCode] ${requestOptions.uri} (${error.type})');
          }

          // Single-flight auto-refresh token if 401 received on an authenticated non-auth endpoint
          final isAuthEndpoint = requestOptions.path.contains('/auth/login') ||
              requestOptions.path.contains('/auth/register') ||
              requestOptions.path.contains('/auth/google') ||
              requestOptions.path.contains('/auth/logout') ||
              requestOptions.path.contains('/auth/refresh-token');

          if (statusCode == 401 &&
              authHeader != null &&
              !requestOptions.extra.containsKey('isRetry') &&
              !isAuthEndpoint) {
            final newToken = await _refreshTokenSingleFlight(authHeader.toString());
            if (newToken != null && newToken.isNotEmpty) {
              if (requestOptions.data is FormData) {
                // Multipart streams cannot be replayed directly; propagate 401 so caller can retry cleanly
                return handler.next(error);
              }
              requestOptions.extra['isRetry'] = true;
              requestOptions.headers['Authorization'] = 'Bearer $newToken';
              try {
                final clonedResponse = await client.fetch(requestOptions);
                return handler.resolve(clonedResponse);
              } on DioException catch (retryError) {
                // Never log out the user if the retried request fails with 404/422/500/network
                return handler.next(retryError);
              } catch (_) {
                return handler.next(error);
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<String?> _refreshTokenSingleFlight(String staleAuthHeader) async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    Dio? refreshDio;
    try {
      refreshDio = Dio(
        BaseOptions(
          baseUrl: ApiEndpoints.defaultBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': staleAuthHeader,
          },
        ),
      );

      final refreshResponse = await refreshDio.post(ApiEndpoints.refreshToken);
      if (refreshResponse.statusCode == 200 &&
          refreshResponse.data?['data']?['token'] != null) {
        final newToken = refreshResponse.data['data']['token'].toString();
        setToken(newToken);
        await onTokenRefreshed?.call(newToken);
        completer.complete(newToken);
        return newToken;
      }
      clearToken();
      onUnauthorized?.call();
      completer.complete(null);
      return null;
    } catch (_) {
      clearToken();
      onUnauthorized?.call();
      completer.complete(null);
      return null;
    } finally {
      refreshDio?.close();
      _refreshCompleter = null;
    }
  }

  static dynamic _redactSensitive(dynamic data) {
    if (data is Map) {
      return data.map((k, v) {
        final key = k.toString().toLowerCase();
        if (key.contains('password') ||
            key.contains('token') ||
            key.contains('authorization') ||
            key.contains('secret')) {
          return MapEntry(k, '***REDACTED***');
        }
        return MapEntry(k, _redactSensitive(v));
      });
    }
    if (data is List) {
      return data.map(_redactSensitive).toList();
    }
    if (data is FormData) {
      return '<FormData fields=${data.fields.length} files=${data.files.length}>';
    }
    return data;
  }

  @override
  void setToken(String token) {
    _authToken = token;
    client.options.headers.remove('Authorization');
  }

  @override
  void clearToken() {
    _authToken = null;
    client.options.headers.remove('Authorization');
  }

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await client.get(
        path,
        queryParameters: queryParameters,
        options: Options(headers: headers),
      );
      return response.data;
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await client.post(
        path,
        data: body,
        queryParameters: queryParameters,
        options: Options(headers: headers),
      );
      return response.data;
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  @override
  Future<dynamic> postMultipart(
    String path, {
    required FormData formData,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await client.post(
        path,
        data: formData,
        queryParameters: queryParameters,
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          headers: headers,
        ),
      );
      return response.data;
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  @override
  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await client.put(
        path,
        data: body,
        queryParameters: queryParameters,
        options: Options(headers: headers),
      );
      return response.data;
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  @override
  Future<dynamic> delete(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await client.delete(
        path,
        data: body,
        queryParameters: queryParameters,
        options: Options(headers: headers),
      );
      return response.data;
    } on DioException catch (e) {
      _handleDioException(e);
    }
  }

  void _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        throw const NetworkException('انقطع الاتصال، تحقق من تشغيل السيرفر أو الشبكة');
      case DioExceptionType.cancel:
        throw const NetworkException('تم إلغاء الطلب');
      case DioExceptionType.badCertificate:
        throw const NetworkException('تعذر التحقق من شهادة الأمان للاتصال بالخادم');
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        final responseData = error.response?.data;
        String message = 'حدث خطأ في معالجة الطلب';
        if (responseData is Map<String, dynamic>) {
          if (responseData['message'] != null) {
            message = responseData['message'].toString();
          }
          if (responseData['errors'] != null && responseData['errors'] is Map) {
            final errors = responseData['errors'] as Map;
            final firstVal = errors.values.firstOrNull;
            if (firstVal is List && firstVal.isNotEmpty) {
              final firstMsg = firstVal.first.toString();
              if (message.contains('and ') ||
                  message.contains('validation') ||
                  message == 'حدث خطأ في معالجة الطلب') {
                message = firstMsg;
              }
            }
          }
        }
        if (kDebugMode) {
          debugPrint('🛑 [ServerException $statusCode]: $message');
        }
        throw ServerException(message, statusCode: statusCode);
      default:
        throw ServerException(
          'حدث خطأ غير متوقع',
          statusCode: error.response?.statusCode,
        );
    }
  }
}
