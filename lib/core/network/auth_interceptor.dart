import 'package:dio/dio.dart';

import '../config/env_config.dart';
import '../constants/api_endpoints.dart';
import '../storage/token_storage.dart';

/// QueuedInterceptor runs errors one-by-one so multiple 401s don't refresh the token twice.
class AuthInterceptor extends QueuedInterceptor {
  final TokenStorage tokenStorage;
  final Dio dio; // Used to retry the failed request after refreshing

  AuthInterceptor({required this.tokenStorage, required this.dio});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip adding token on login/refresh endpoints
    if (options.path == ApiEndpoints.login ||
        options.path == ApiEndpoints.refreshToken) {
      return handler.next(options);
    }

    // Read saved token and attach it to the Authorization header
    final token = await tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    // 401 means the access token expired
    final isUnauthorized = err.response?.statusCode == 401;
    final isRefreshCall = err.requestOptions.path == ApiEndpoints.refreshToken;

    if (!isUnauthorized || isRefreshCall) {
      return handler.next(err);
    }

    try {
      final refreshToken = await tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await tokenStorage.clearTokens();
        return handler.next(err);
      }

      // Use a separate clean Dio instance so this call doesn't trigger AuthInterceptor again
      final refreshDio = Dio(BaseOptions(baseUrl: EnvConfig.baseUrl));
      final response = await refreshDio.post(
        ApiEndpoints.refreshToken,
        data: {'refresh_token': refreshToken},
      );

      final newAccessToken = response.data['access_token'] as String;
      final newRefreshToken = response.data['refresh_token'] as String;

      // Save the new tokens
      await tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );

      // Retry the original failed request with the new access token
      final retryOptions = err.requestOptions;
      retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';
      final retryResponse = await dio.fetch(retryOptions);

      return handler.resolve(retryResponse);
    } catch (_) {
      // Refresh failed (e.g. refresh token also expired) -> log user out locally
      await tokenStorage.clearTokens();
      return handler.next(err);
    }
  }
}
