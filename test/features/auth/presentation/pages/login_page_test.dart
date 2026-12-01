// ============================================================================
// TEST TYPE: WIDGET TEST (Presentation / UI)
// Renders LoginPage in memory and tests form validation, spinner, & SnackBars.
// ============================================================================

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pulse_link/app/router/app_router.dart';
import 'package:pulse_link/core/error/failures.dart';
import 'package:pulse_link/features/auth/domain/entities/user_entity.dart';
import 'package:pulse_link/features/auth/domain/repositories/auth_repository.dart';
import 'package:pulse_link/features/auth/domain/usecases/login_usecase.dart';
import 'package:pulse_link/features/auth/presentation/bloc/login_bloc.dart';
import 'package:pulse_link/features/auth/presentation/pages/login_page.dart';

/// Fake AuthRepository whose login() completes only when we tell it to.
class FakeAuthRepository implements AuthRepository {
  Completer<Either<Failure, UserEntity>> _completer = Completer();
  int loginCalls = 0;

  /// Call this BEFORE the tap to set up what login() will eventually return.
  void completeNextWith(Either<Failure, UserEntity> result) {
    _completer = Completer();
    _pendingResult = result;
  }

  Either<Failure, UserEntity>? _pendingResult;

  /// Call this AFTER the tap to let login() finish and return the result.
  void finish() {
    if (!_completer.isCompleted && _pendingResult != null) {
      _completer.complete(_pendingResult);
    }
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    return _completer.future;
  }
}

void main() {
  late FakeAuthRepository fakeRepository;
  late LoginBloc loginBloc;

  setUp(() {
    fakeRepository = FakeAuthRepository();
    loginBloc = LoginBloc(loginUseCase: LoginUseCase(fakeRepository));
  });

  tearDown(() async {
    await loginBloc.close();
  });

  Widget buildTestablePage() {
    final router = GoRouter(
      initialLocation: AppRoutes.login,
      routes: [
        GoRoute(
          path: AppRoutes.login,
          builder: (_, __) => BlocProvider<LoginBloc>.value(
            value: loginBloc,
            child: const LoginPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.dashboard,
          builder: (_, __) => const Scaffold(body: Text('Dashboard')),
        ),
      ],
    );

    return MaterialApp.router(routerConfig: router);
  }

  /// Fills valid email & password and taps Log In.
  Future<void> submitValidForm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).first, 'user@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'password123');
    await tester.pump();
    await tester.tap(find.text('Log In'));
  }

  group('LoginPage Widget Tests', () {
    testWidgets('shows validation errors and does not submit when fields are empty', (tester) async {
      fakeRepository.completeNextWith(const Left(ServerFailure('unused')));

      await tester.pumpWidget(buildTestablePage());
      await tester.tap(find.text('Log In'));
      await tester.pump();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
      expect(fakeRepository.loginCalls, 0);
    });

    testWidgets('shows loading spinner while waiting for login response', (tester) async {
      // Set up what login will return, but don't finish() yet — it stays pending.
      fakeRepository.completeNextWith(const Left(ServerFailure('unused')));

      await tester.pumpWidget(buildTestablePage());
      await submitValidForm(tester);

      // Let the BLoC's async event handler start and emit LoginLoading.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(fakeRepository.loginCalls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Log In'), findsNothing);

      // Clean up: let the pending future complete so the test doesn't leak.
      fakeRepository.finish();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    });

    testWidgets('shows error SnackBar when login fails', (tester) async {
      fakeRepository.completeNextWith(const Left(ServerFailure('Invalid credentials')));

      await tester.pumpWidget(buildTestablePage());
      await submitValidForm(tester);

      // Let BLoC start processing (emits LoginLoading).
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      // Now let login() finish with the failure.
      fakeRepository.finish();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(fakeRepository.loginCalls, 1);
      expect(find.text('Invalid credentials'), findsOneWidget);
    });

    testWidgets('shows welcome SnackBar when login succeeds', (tester) async {
      const user = UserEntity(id: '1', name: 'Alex', email: 'alex@example.com');
      fakeRepository.completeNextWith(const Right(user));

      await tester.pumpWidget(buildTestablePage());
      await submitValidForm(tester);

      // Let BLoC start processing.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      // Let login() finish with success.
      fakeRepository.finish();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();

      expect(fakeRepository.loginCalls, 1);
      expect(find.text('Welcome, Alex!'), findsOneWidget);
    });
  });
}
