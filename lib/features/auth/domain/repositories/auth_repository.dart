import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

/// Abstract contract for authentication.
/// The data layer will implement this later using Dio and TokenStorage.
abstract interface class AuthRepository {
  /// Logs the user in with email & password.
  /// Returns Either a [Failure] (Left = error) or a [UserEntity] (Right = success).
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  });
}
