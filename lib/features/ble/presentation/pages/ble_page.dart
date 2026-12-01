import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/ble_bloc.dart';
import '../bloc/ble_event.dart';
import '../bloc/ble_state.dart';

class BlePage extends StatefulWidget {
  const BlePage({super.key});

  @override
  State<BlePage> createState() => _BlePageState();
}

class _BlePageState extends State<BlePage> {
  // Replace these two UUIDs with the Service & Characteristic UUIDs in your ESP32 code
  static const _defaultServiceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const _defaultCharUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';

  final _signalController = TextEditingController(text: 'ON');

  @override
  void dispose() {
    _signalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('BLE ESP32 Control')),
      body: BlocConsumer<BleBloc, BleState>(
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.errorMessage!)),
            );
          } else if (state.statusMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.statusMessage!)),
            );
          }
        },
        builder: (context, state) {
          final connected = state.connectedDevice;

          // If connected to ESP32, show simple Send Signal controls
          if (connected != null) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Connected to: ${connected.name}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _signalController,
                    decoration: const InputDecoration(
                      labelText: 'Signal to send (e.g. ON / OFF)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () {
                      context.read<BleBloc>().add(
                            BleSignalSent(
                              serviceUuid: _defaultServiceUuid,
                              characteristicUuid: _defaultCharUuid,
                              message: _signalController.text,
                            ),
                          );
                    },
                    child: const Text('Send Signal'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      context.read<BleBloc>().add(const BleDisconnectRequested());
                    },
                    child: const Text('Disconnect'),
                  ),
                ],
              ),
            );
          }

          // Otherwise, show Scan button & list of found devices
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: state.isScanning || state.isConnecting
                        ? null
                        : () => context.read<BleBloc>().add(
                              const BleScanStarted(),
                            ),
                    icon: const Icon(Icons.bluetooth_searching),
                    label: Text(
                      state.isScanning
                          ? 'Scanning...'
                          : state.isConnecting
                              ? 'Connecting...'
                              : 'Scan for ESP32',
                    ),
                  ),
                ),
              ),
              Expanded(
                child: state.devices.isEmpty
                    ? const Center(child: Text('No BLE devices found yet.'))
                    : ListView.builder(
                        itemCount: state.devices.length,
                        itemBuilder: (context, index) {
                          final device = state.devices[index];
                          return ListTile(
                            leading: const Icon(Icons.bluetooth),
                            title: Text(device.name),
                            subtitle: Text('${device.id}  (RSSI: ${device.rssi})'),
                            trailing: const Text('Connect'),
                            onTap: () => context.read<BleBloc>().add(
                                  BleConnectRequested(device),
                                ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
