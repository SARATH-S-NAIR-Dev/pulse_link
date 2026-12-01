import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_router.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bluetooth_searching),
            tooltip: 'BLE Scan',
            onPressed: () => context.push(AppRoutes.ble),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.bluetooth_searching, size: 32),
                title: const Text('BLE Device Scanner'),
                subtitle: const Text('Scan and connect to nearby ESP32 devices'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.ble),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
