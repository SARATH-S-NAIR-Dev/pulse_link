// ============================================================================
// TEST TYPE: UNIT TEST (Data / Repository)
// Tests AuthRepositoryImpl alone (offline check, API call, token save, errors).
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:pulse_link/core/error/exceptions.dart';
import 'package:pulse_link/core/error/failures.dart';
import 'package:pulse_link/core/network/network_info.dart';
import 'package:pulse_link/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:pulse_link/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pulse_link/features/auth/data/models/login_request_model.dart';
import 'package:pulse_link/features/auth/data/models/login_response_model.dart';
import 'package:pulse_link/features/auth/data/models/user_model.dart';
import 'package:pulse_link/features/auth/data/repositories/auth_repository_impl.dart';

class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  LoginResponseModel? responseToReturn;
  Exception? exceptionToThrow;
  int loginCalls = 0;

  @override
  Future<LoginResponseModel> login(LoginRequestModel request) async {
    loginCalls++;
    if (exceptionToThrow != null) throw exceptionToThrow!;
    return responseToReturn!;
  }
}

class FakeAuthLocalDataSource implements AuthLocalDataSource {
  Exception? exceptionToThrow;
  String? savedAccessToken;
  String? savedRefreshToken;
  int saveTokensCalls = 0;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    saveTokensCalls++;
    if (exceptionToThrow != null) throw exceptionToThrow!;
    savedAccessToken = accessToken;
    savedRefreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens() async {}
}

class FakeNetworkInfo implements NetworkInfo {
  bool connected = true;

  @override
  Future<bool> get isConnected async => connected;
}

void main() {
  late FakeAuthRemoteDataSource fakeRemote;
  late FakeAuthLocalDataSource fakeLocal;
  late FakeNetworkInfo fakeNetworkInfo;
  late AuthRepositoryImpl repository;

  setUp(() {
    fakeRemote = FakeAuthRemoteDataSource();
    fakeLocal = FakeAuthLocalDataSource();
    fakeNetworkInfo = FakeNetworkInfo();
    repository = AuthRepositoryImpl(
      remoteDataSource: fakeRemote,
      localDataSource: fakeLocal,
      networkInfo: fakeNetworkInfo,
    );
  });

  const tEmail = 'test@example.com';
  const tPassword = 'password123';
  const tUser = UserModel(id: '1', name: 'Test', email: tEmail);
  const tResponse = LoginResponseModel(
    accessToken: 'access',
    refreshToken: 'refresh',
    user: tUser,
  );

  group('AuthRepositoryImpl.login', () {
    test('returns NetworkFailure without calling remote when offline', () async {
      fakeNetworkInfo.connected = false;

      final result = await repository.login(email: tEmail, password: tPassword);

      expect(result, const Left(NetworkFailure()));
      expect(fakeRemote.loginCalls, 0);
      expect(fakeLocal.saveTokensCalls, 0);
    });

    test('saves tokens locally and returns UserEntity when online and login succeeds', () async {
      fakeNetworkInfo.connected = true;
      fakeRemote.responseToReturn = tResponse;

      final result = await repository.login(email: tEmail, password: tPassword);

      expect(result, const Right(tUser));
      expect(fakeLocal.saveTokensCalls, 1);
      expect(fakeLocal.savedAccessToken, 'access');
      expect(fakeLocal.savedRefreshToken, 'refresh');
    });

    test('returns ServerFailure when remote throws ServerException', () async {
      fakeNetworkInfo.connected = true;
      fakeRemote.exceptionToThrow = const ServerException(
        message: 'Invalid password',
        statusCode: 401,
      );

      final result = await repository.login(email: tEmail, password: tPassword);

      expect(result, const Left(ServerFailure('Invalid password')));
      expect(fakeLocal.saveTokensCalls, 0);
    });

    test('returns CacheFailure when local storage throws CacheException', () async {
      fakeNetworkInfo.connected = true;
      fakeRemote.responseToReturn = tResponse;
      fakeLocal.exceptionToThrow = const CacheException(message: 'Disk full');

      final result = await repository.login(email: tEmail, password: tPassword);

      expect(result, const Left(CacheFailure('Disk full')));
    });
  });
}
