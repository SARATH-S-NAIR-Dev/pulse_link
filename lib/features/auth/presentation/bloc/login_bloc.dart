import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/login_usecase.dart';
import 'login_event.dart';
import 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final LoginUseCase loginUseCase;

  LoginBloc({required this.loginUseCase}) : super(const LoginInitial()) {
    // Tell BLoC what function to run when LoginSubmitted arrives
    on<LoginSubmitted>(_onLoginSubmitted);
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    // 1. Show loading spinner on the button
    emit(const LoginLoading());

    // 2. Call our LoginUseCase (clean up extra spaces around email)
    final result = await loginUseCase(
      LoginParams(email: event.email.trim(), password: event.password),
    );

    // 3. fold() handles both cases: Left = Failure, Right = UserEntity
    result.fold(
      (failure) => emit(LoginFailure(failure.message)),
      (user) => emit(LoginSuccess(user)),
    );
  }
}
