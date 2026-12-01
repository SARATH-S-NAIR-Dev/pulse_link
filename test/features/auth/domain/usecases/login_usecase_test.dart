// ============================================================================
// TEST TYPE: UNIT TEST (Domain / UseCase)
// Tests LoginUseCase alone using a fake AuthRepository.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:pulse_link/core/error/failures.dart';
import 'package:pulse_link/features/auth/domain/entities/user_entity.dart';
import 'package:pulse_link/features/auth/domain/repositories/auth_repository.dart';
import 'package:pulse_link/features/auth/domain/usecases/login_usecase.dart';

/// Simple fake AuthRepository using only flutter_test.
class FakeAuthRepository implements AuthRepository {
  Either<Failure, UserEntity>? nextResult;
  String? lastEmail;
  String? lastPassword;
  int loginCalls = 0;

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    lastEmail = email;
    lastPassword = password;
    return nextResult!;
  }
}

void main() {
  late FakeAuthRepository fakeRepository;
  late LoginUseCase useCase;

  setUp(() {
    fakeRepository = FakeAuthRepository();
    useCase = LoginUseCase(fakeRepository);
  });

  const tEmail = 'test@example.com';
  const tPassword = 'password123';
  const tUser = UserEntity(id: '1', name: 'Test User', email: tEmail);

  group('LoginUseCase', () {
    test('returns UserEntity from repository on success', () async {
      fakeRepository.nextResult = const Right(tUser);

      final result = await useCase(
        const LoginParams(email: tEmail, password: tPassword),
      );

      expect(result, const Right(tUser));
      expect(fakeRepository.loginCalls, 1);
      expect(fakeRepository.lastEmail, tEmail);
      expect(fakeRepository.lastPassword, tPassword);
    });

    test('returns Failure from repository on error', () async {
      const tFailure = ServerFailure('Invalid credentials');
      fakeRepository.nextResult = const Left(tFailure);

      final result = await useCase(
        const LoginParams(email: tEmail, password: tPassword),
      );

      expect(result, const Left(tFailure));
    });
  });
}
