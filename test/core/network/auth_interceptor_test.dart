// ============================================================================
// TEST TYPE: UNIT TEST (Core / Network)
// Tests AuthInterceptor alone (attaching Bearer tokens & handling 401 errors).
// ============================================================================

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_link/core/constants/api_endpoints.dart';
import 'package:pulse_link/core/network/auth_interceptor.dart';
import 'package:pulse_link/core/storage/token_storage.dart';

/// Simple fake TokenStorage using only flutter_test (no mocktail needed).
class FakeTokenStorage implements TokenStorage {
  String? accessToken;
  String? refreshToken;
  int getAccessTokenCalls = 0;
  int getRefreshTokenCalls = 0;
  int clearTokensCalls = 0;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<String?> getAccessToken() async {
    getAccessTokenCalls++;
    return accessToken;
  }

  @override
  Future<String?> getRefreshToken() async {
    getRefreshTokenCalls++;
    return refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    clearTokensCalls++;
    accessToken = null;
    refreshToken = null;
  }
}

class FakeDio extends Fake implements Dio {}

class FakeRequestInterceptorHandler extends Fake
    implements RequestInterceptorHandler {
  RequestOptions? forwardedOptions;

  @override
  void next(RequestOptions requestOptions) {
    forwardedOptions = requestOptions;
  }
}

class FakeErrorInterceptorHandler extends Fake
    implements ErrorInterceptorHandler {
  DioException? forwardedError;

  @override
  void next(DioException err) {
    forwardedError = err;
  }
}

void main() {
  late FakeTokenStorage fakeTokenStorage;
  late FakeDio fakeDio;
  late AuthInterceptor interceptor;

  setUp(() {
    fakeTokenStorage = FakeTokenStorage();
    fakeDio = FakeDio();
    interceptor = AuthInterceptor(
      tokenStorage: fakeTokenStorage,
      dio: fakeDio,
    );
  });

  group('AuthInterceptor.onRequest', () {
    test('does not attach Authorization header on login endpoint', () async {
      final options = RequestOptions(path: ApiEndpoints.login);
      final handler = FakeRequestInterceptorHandler();

      await interceptor.onRequest(options, handler);

      expect(handler.forwardedOptions?.headers['Authorization'], isNull);
      expect(fakeTokenStorage.getAccessTokenCalls, 0);
    });

    test('does not attach Authorization header on refresh endpoint', () async {
      final options = RequestOptions(path: ApiEndpoints.refreshToken);
      final handler = FakeRequestInterceptorHandler();

      await interceptor.onRequest(options, handler);

      expect(handler.forwardedOptions?.headers['Authorization'], isNull);
      expect(fakeTokenStorage.getAccessTokenCalls, 0);
    });

    test('attaches Bearer token on protected endpoints when token exists', () async {
      fakeTokenStorage.accessToken = 'jwt_token_abc';

      final options = RequestOptions(path: '/profile');
      final handler = FakeRequestInterceptorHandler();

      await interceptor.onRequest(options, handler);

      expect(
        handler.forwardedOptions?.headers['Authorization'],
        'Bearer jwt_token_abc',
      );
    });
  });

  group('AuthInterceptor.onError', () {
    test('forwards non-401 errors without touching tokenStorage', () async {
      final requestOptions = RequestOptions(path: '/profile');
      final err = DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 500),
      );
      final handler = FakeErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      expect(handler.forwardedError, err);
      expect(fakeTokenStorage.getRefreshTokenCalls, 0);
    });

    test('clears tokens and forwards error when 401 occurs with no refresh token', () async {
      fakeTokenStorage.refreshToken = null;

      final requestOptions = RequestOptions(path: '/profile');
      final err = DioException(
        requestOptions: requestOptions,
        response: Response(requestOptions: requestOptions, statusCode: 401),
      );
      final handler = FakeErrorInterceptorHandler();

      await interceptor.onError(err, handler);

      expect(fakeTokenStorage.clearTokensCalls, 1);
      expect(handler.forwardedError, err);
    });
  });
}
