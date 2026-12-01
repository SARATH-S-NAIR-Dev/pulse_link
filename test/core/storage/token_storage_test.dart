// ============================================================================
// TEST TYPE: UNIT TEST (Core / Storage)
// Tests TokenStorageImpl alone using flutter_secure_storage's built-in mock.
// ============================================================================

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse_link/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TokenStorageImpl tokenStorage;

  setUp(() {
    // Built-in mock support from flutter_secure_storage (no mocktail needed)
    FlutterSecureStorage.setMockInitialValues({});
    tokenStorage = const TokenStorageImpl(FlutterSecureStorage());
  });

  group('TokenStorageImpl', () {
    test('saveTokens stores access and refresh tokens', () async {
      await tokenStorage.saveTokens(
        accessToken: 'access_123',
        refreshToken: 'refresh_456',
      );

      expect(await tokenStorage.getAccessToken(), 'access_123');
      expect(await tokenStorage.getRefreshToken(), 'refresh_456');
    });

    test('clearTokens removes both access and refresh tokens', () async {
      await tokenStorage.saveTokens(
        accessToken: 'access_123',
        refreshToken: 'refresh_456',
      );

      await tokenStorage.clearTokens();

      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
    });
  });
}
