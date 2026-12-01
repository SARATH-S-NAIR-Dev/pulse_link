import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/login_bloc.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/ble/presentation/bloc/ble_bloc.dart';
import '../../features/ble/presentation/pages/ble_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../di/injection_container.dart';

class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String ble = '/ble';
}

/// App-wide router configuration.
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.login,
  routes: [
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) {
        // Give LoginPage its own LoginBloc from GetIt
        return BlocProvider(
          create: (_) => sl<LoginBloc>(),
          child: const LoginPage(),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.dashboard,
      builder: (context, state) => const DashboardPage(),
    ),
    GoRoute(
      path: AppRoutes.ble,
      builder: (context, state) {
        // Give BlePage its own BleBloc from GetIt
        return BlocProvider(
          create: (_) => sl<BleBloc>(),
          child: const BlePage(),
        );
      },
    ),
  ],
);
