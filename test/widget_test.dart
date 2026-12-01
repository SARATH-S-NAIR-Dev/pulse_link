// ============================================================================
// TEST TYPE: WIDGET TEST (App Smoke Test)
// Boots the root App widget, verifies Splash, then verifies Login screen loads.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:pulse_link/app/app.dart';
import 'package:pulse_link/app/di/injection_container.dart';
import 'package:pulse_link/core/storage/token_storage.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

void main() {
  setUp(() async {
    await sl.reset();
    await initDependencies();
    sl.allowReassignment = true;
    sl.registerLazySingleton<TokenStorage>(() => _FakeTokenStorage());
  });

  testWidgets('App renders Splash then Login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    expect(find.text('PulseLink'), findsOneWidget);

    // Advance past the 1800ms Splash timer and let GoRouter transition to Login.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Log In'), findsOneWidget);
  });
}
