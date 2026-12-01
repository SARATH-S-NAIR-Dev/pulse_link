// ============================================================================
// TEST TYPE: INTEGRATION TEST (End-to-End Flow)
// Boots the full App (GoRouter + GetIt + LoginBloc + UseCase + Repository +
// TokenStorage) and tests the complete login journey from UI down to storage.
// ============================================================================

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pulse_link/app/app.dart';
import 'package:pulse_link/app/di/injection_container.dart';
import 'package:pulse_link/core/network/network_info.dart';
import 'package:pulse_link/core/storage/token_storage.dart';
import 'package:pulse_link/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pulse_link/features/auth/data/models/login_request_model.dart';
import 'package:pulse_link/features/auth/data/models/login_response_model.dart';
import 'package:pulse_link/features/auth/data/models/user_model.dart';

/// Fake remote API so the end-to-end test doesn't depend on a live server.
class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  @override
  Future<LoginResponseModel> login(LoginRequestModel request) async {
    return LoginResponseModel(
      accessToken: 'e2e_access_token',
      refreshToken: 'e2e_refresh_token',
      user: UserModel(
        id: '99',
        name: 'Integration User',
        email: request.email,
      ),
    );
  }
}

class FakeNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await sl.reset();
    await initDependencies();

    // Swap only the network boundary (API + connectivity) while keeping
    // the real App, GoRouter, LoginBloc, LoginUseCase, AuthRepositoryImpl,
    // AuthLocalDataSource, and TokenStorage wired together.
    sl.unregister<AuthRemoteDataSource>();
    sl.registerLazySingleton<AuthRemoteDataSource>(
      () => FakeAuthRemoteDataSource(),
    );

    sl.unregister<NetworkInfo>();
    sl.registerLazySingleton<NetworkInfo>(() => FakeNetworkInfo());
  });

  testWidgets('full login flow saves tokens and shows welcome message', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    // 1. Verify empty submit shows validation errors
    await tester.tap(find.text('Log In'));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    // 2. Enter valid credentials and submit
    await tester.enterText(find.byType(TextFormField).first, 'e2e@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.pump();
    await tester.tap(find.text('Log In'));

    // Let real async BLoC -> UseCase -> Repository -> TokenStorage finish
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();

    // 3. Verify UI shows welcome SnackBar AND tokens were saved to TokenStorage
    expect(find.text('Welcome, Integration User!'), findsOneWidget);
    expect(await sl<TokenStorage>().getAccessToken(), 'e2e_access_token');
    expect(await sl<TokenStorage>().getRefreshToken(), 'e2e_refresh_token');
  });
}
