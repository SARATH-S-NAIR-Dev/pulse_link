import 'package:equatable/equatable.dart';

/// Base class for all failures in the app.
/// Extending Equatable lets BLoC compare two failures easily (e.g. in tests or state checks).
abstract class Failure extends Equatable {
  final String message; // Human-friendly message we can show on screen

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Returned when the server/API gives an error.
class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

/// Returned when local storage (cache/tokens) fails.
class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

/// Returned when the user is offline or the connection fails.
class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No internet connection. Please try again.',
  ]);
}

/// Returned when a Bluetooth (BLE) operation fails.
class BleFailure extends Failure {
  const BleFailure(super.message);
}
