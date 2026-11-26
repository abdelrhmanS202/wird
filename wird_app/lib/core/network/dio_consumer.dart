import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../errors/exceptions.dart';
import 'api_consumer.dart';

class DioConsumer implements ApiConsumer {
  final Dio client;
  Future<void> Function(String newToken)? onTokenRefreshed;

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
        onError: (DioException error, handler) async {
          final statusCode = error.response?.statusCode;
          final requestOptions = error.requestOptions;
          final authHeader = requestOptions.headers['Authorization'];

          // Auto-refresh token if 401 received on an authenticated non-auth endpoint
          if (statusCode == 401 &&
              authHeader != null &&
              !requestOptions.extra.containsKey('isRetry') &&
              !requestOptions.path.contains('/auth/login') &&
              !requestOptions.path.contains('/auth/register')) {
            try {
              final refreshDio = Dio(
                BaseOptions(
                  baseUrl: ApiEndpoints.defaultBaseUrl,
                  headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'Authorization': authHeader,
                  },
                ),
              );

              final refreshResponse = await refreshDio.post(ApiEndpoints.refreshToken);
              if (refreshResponse.statusCode == 200 && refreshResponse.data?['data']?['token'] != null) {
                final newToken = refreshResponse.data['data']['token'].toString();
                setToken(newToken);
                await onTokenRefreshed?.call(newToken);

                requestOptions.extra['isRetry'] = true;
                requestOptions.headers['Authorization'] = 'Bearer $newToken';
                final clonedResponse = await client.fetch(requestOptions);
                return handler.resolve(clonedResponse);
              }
            } catch (_) {
              // Gracefully continue; don't break offline experience
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  @override
  void setToken(String token) {
    client.options.headers['Authorization'] = 'Bearer $token';
  }

  @override
  void clearToken() {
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
      case DioExceptionType.badResponse:
        final responseData = error.response?.data;
        String message = 'حدث خطأ في معالجة الطلب';
        if (responseData is Map<String, dynamic>) {
          if (responseData['message'] != null) {
            message = responseData['message'].toString();
          } else if (responseData['errors'] != null && responseData['errors'] is Map) {
            final errors = responseData['errors'] as Map;
            if (errors.isNotEmpty) {
              final firstField = errors.values.first;
              if (firstField is List && firstField.isNotEmpty) {
                message = firstField.first.toString();
              } else {
                message = firstField.toString();
              }
            }
          }
        }
        throw ServerException(message);
      default:
        throw const ServerException('حدث خطأ غير متوقع');
    }
  }
}
