import 'package:dio/dio.dart';
import '../config/env_config.dart';
import '../error/exceptions.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

/// Main API client used by all remote datasources to talk to the backend.
class DioClient {
  late final Dio _dio;

  DioClient({required TokenStorage tokenStorage}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: EnvConfig.baseUrl,
        connectTimeout: EnvConfig.connectTimeout,
        receiveTimeout: EnvConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Attach AuthInterceptor to automatically add tokens & handle 401 refresh
    _dio.interceptors.add(
      AuthInterceptor(tokenStorage: tokenStorage, dio: _dio),
    );

    // Only print API logs in dev/staging, never in production
    if (EnvConfig.enableLogging) {
      _dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true),
      );
    }
  }

  /// Sends a GET request and converts any Dio error into our own Exception.
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<T>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Sends a POST request and converts any Dio error into our own Exception.
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Converts DioException into clean ServerException or NetworkException.
  Exception _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.badResponse:
        // Try to read the error message sent by your backend
        final data = e.response?.data;
        String message = 'Something went wrong. Please try again.';
        if (data is Map<String, dynamic> && data['message'] is String) {
          message = data['message'] as String;
        }
        return ServerException(
          message: message,
          statusCode: e.response?.statusCode,
        );
      default:
        return const ServerException(message: 'Unexpected error occurred.');
    }
  }
}
