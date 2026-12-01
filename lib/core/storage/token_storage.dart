import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Contract (rules) for saving and reading auth tokens.
abstract interface class TokenStorage {
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> clearTokens();
}

/// Real implementation using FlutterSecureStorage (encrypted on Android & iOS).
class TokenStorageImpl implements TokenStorage {
  final FlutterSecureStorage _storage;

  // Keys used to store values in secure storage
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  const TokenStorageImpl(this._storage);

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    // Save both tokens at the same time
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  @override
  Future<String?> getAccessToken() async {
    try {
      return await _storage.read(key: _accessTokenKey);
    } catch (_) {
      // If device storage gets corrupted (e.g. after app reinstall), clear it safely
      await clearTokens();
      return null;
    }
  }

  @override
  Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: _refreshTokenKey);
    } catch (_) {
      await clearTokens();
      return null;
    }
  }

  @override
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
    ]);
  }
}
