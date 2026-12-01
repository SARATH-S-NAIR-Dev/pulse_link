import 'package:equatable/equatable.dart';

import '../../domain/entities/user_entity.dart';

/// Base class for all Login UI states.
sealed class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

/// Initial state when the screen first opens.
final class LoginInitial extends LoginState {
  const LoginInitial();
}

/// Shown while waiting for the login API to respond.
final class LoginLoading extends LoginState {
  const LoginLoading();
}

/// Shown when login succeeds and we have the logged-in user.
final class LoginSuccess extends LoginState {
  final UserEntity user;

  const LoginSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

/// Shown when login fails (wrong password, no internet, server error).
final class LoginFailure extends LoginState {
  final String message;

  const LoginFailure(this.message);

  @override
  List<Object?> get props => [message];
}
