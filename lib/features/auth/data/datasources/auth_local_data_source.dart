import '../../../../core/error/exceptions.dart';
import '../../../../core/storage/token_storage.dart';

/// Contract for local auth storage operations.
abstract interface class AuthLocalDataSource {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clearTokens();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final TokenStorage tokenStorage;

  const AuthLocalDataSourceImpl(this.tokenStorage);

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } catch (e) {
      throw CacheException(message: 'Failed to save login session: $e');
    }
  }

  @override
  Future<void> clearTokens() async {
    try {
      await tokenStorage.clearTokens();
    } catch (e) {
      throw CacheException(message: 'Failed to clear login session: $e');
    }
  }
}
