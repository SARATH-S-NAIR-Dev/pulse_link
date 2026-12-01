import '../../../../core/config/env_config.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/login_request_model.dart';
import '../models/login_response_model.dart';
import '../models/user_model.dart';

/// Contract for calling auth APIs on the server.
abstract interface class AuthRemoteDataSource {
  Future<LoginResponseModel> login(LoginRequestModel request);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final DioClient dioClient;

  const AuthRemoteDataSourceImpl(this.dioClient);

  @override
  Future<LoginResponseModel> login(LoginRequestModel request) async {
    // Dev mock when no real backend URL is configured yet
    if (EnvConfig.environment == AppEnvironment.dev &&
        EnvConfig.baseUrl.contains('example.com')) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return LoginResponseModel(
        accessToken: 'dev_access_token',
        refreshToken: 'dev_refresh_token',
        user: UserModel(
          id: '1',
          name: request.email.split('@').first,
          email: request.email,
        ),
      );
    }

    final response = await dioClient.post<Map<String, dynamic>>(
      ApiEndpoints.login,
      data: request.toJson(),
    );

    final data = response.data;
    if (data == null) {
      throw const ServerException(message: 'Empty response from server.');
    }

    return LoginResponseModel.fromJson(data);
  }
}
