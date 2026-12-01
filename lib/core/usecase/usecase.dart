import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../error/failures.dart';

/// Every UseCase in the app takes [Params] as input
/// and returns Either a [Failure] (Left = error) or [Result] (Right = success).
abstract interface class UseCase<Result, Params> {
  Future<Either<Failure, Result>> call(Params params);
}

/// Use this when a UseCase does not need any input parameters (for example: LogoutUseCase).
class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}
