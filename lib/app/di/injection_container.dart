import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/network_info.dart';
import '../../core/storage/token_storage.dart';
import '../../features/auth/data/datasources/auth_local_data_source.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/presentation/bloc/login_bloc.dart';
import '../../features/ble/data/repositories/ble_repository_impl.dart';
import '../../features/ble/domain/repositories/ble_repository.dart';
import '../../features/ble/presentation/bloc/ble_bloc.dart';

/// "sl" stands for Service Locator. It holds all registered dependencies.
final sl = GetIt.instance;

/// Call this once in main.dart before runApp().
Future<void> initDependencies() async {
  // ---------------- External packages ----------------
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(),
  );
  sl.registerLazySingleton<Connectivity>(() => Connectivity());

  // ---------------- Core ----------------
  sl.registerLazySingleton<TokenStorage>(() => TokenStorageImpl(sl()));
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()));
  sl.registerLazySingleton<DioClient>(() => DioClient(tokenStorage: sl()));

  // ---------------- Auth Feature ----------------
  // Data sources
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl()),
  );

  // Repository (connects abstract AuthRepository to real AuthRepositoryImpl)
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );

  // UseCases
  sl.registerLazySingleton<LoginUseCase>(() => LoginUseCase(sl()));

  // BLoC: use registerFactory so each screen gets a fresh LoginBloc
  sl.registerFactory<LoginBloc>(() => LoginBloc(loginUseCase: sl()));

  // ---------------- BLE Feature ----------------
  sl.registerLazySingleton<BleRepository>(() => BleRepositoryImpl());
  sl.registerFactory<BleBloc>(() => BleBloc(bleRepository: sl()));
}
