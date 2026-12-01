import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/di/injection_container.dart';

Future<void> main() async {
  // Required before calling async setup (like GetIt / FlutterSecureStorage) before runApp
  WidgetsFlutterBinding.ensureInitialized();

  // Register all dependencies
  await initDependencies();

  // Start the app
  runApp(const App());
}
