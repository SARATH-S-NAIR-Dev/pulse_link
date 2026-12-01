// ============================================================================
// TEST TYPE: UNIT TEST — BLoC (Presentation / State)
// Tests LoginBloc state transitions (Initial -> Loading -> Success / Failure).
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:pulse_link/core/error/failures.dart';
import 'package:pulse_link/features/auth/domain/entities/user_entity.dart';
import 'package:pulse_link/features/auth/domain/repositories/auth_repository.dart';
import 'package:pulse_link/features/auth/domain/usecases/login_usecase.dart';
import 'package:pulse_link/features/auth/presentation/bloc/login_bloc.dart';
import 'package:pulse_link/features/auth/presentation/bloc/login_event.dart';
import 'package:pulse_link/features/auth/presentation/bloc/login_state.dart';

class FakeAuthRepository implements AuthRepository {
  Either<Failure, UserEntity>? nextResult;
  String? lastEmail;
  String? lastPassword;

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    lastPassword = password;
    return nextResult!;
  }
}

void main() {
  late FakeAuthRepository fakeRepository;
  late LoginBloc bloc;

  setUp(() {
    fakeRepository = FakeAuthRepository();
    bloc = LoginBloc(loginUseCase: LoginUseCase(fakeRepository));
  });

  tearDown(() async {
    await bloc.close();
  });

  const tUser = UserEntity(
    id: '1',
    name: 'Test User',
    email: 'test@example.com',
  );

  group('LoginBloc', () {
    test('initial state is LoginInitial', () {
      expect(bloc.state, const LoginInitial());
    });

    test('emits [LoginLoading, LoginSuccess] and trims email when login succeeds', () async {
      fakeRepository.nextResult = const Right(tUser);

      // Listen for the expected sequence of states using flutter_test's emitsInOrder
      final expectation = expectLater(
        bloc.stream,
        emitsInOrder(const [
          LoginLoading(),
          LoginSuccess(tUser),
        ]),
      );

      bloc.add(
        const LoginSubmitted(
          email: '  test@example.com  ',
          password: 'password123',
        ),
      );

      await expectation;
      expect(fakeRepository.lastEmail, 'test@example.com');
      expect(fakeRepository.lastPassword, 'password123');
    });

    test('emits [LoginLoading, LoginFailure] when login fails', () async {
      fakeRepository.nextResult = const Left(ServerFailure('Invalid credentials'));

      final expectation = expectLater(
        bloc.stream,
        emitsInOrder(const [
          LoginLoading(),
          LoginFailure('Invalid credentials'),
        ]),
      );

      bloc.add(
        const LoginSubmitted(
          email: 'test@example.com',
          password: 'wrong',
        ),
      );

      await expectation;
    });
  });
}
