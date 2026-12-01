import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/entities/ble_gatt_entity.dart';
import '../../domain/entities/ble_message_entity.dart';
import '../bloc/ble_bloc.dart';
import '../bloc/ble_event.dart';
import '../bloc/ble_state.dart';

class BlePage extends StatefulWidget {
  const BlePage({super.key});

  @override
  State<BlePage> createState() => _BlePageState();
}

class _BlePageState extends State<BlePage> {
  final _commandController = TextEditingController();
  final _filterController = TextEditingController();
  final _scrollController = ScrollController();
  bool _appendNewline = true;

  static const _quickCommands = ['ON', 'OFF', 'STATUS', 'PING'];

  @override
  void dispose() {
    _commandController.dispose();
    _filterController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendCommand(BleState state, String rawCommand) {
    final trimmed = rawCommand.trim();
    if (trimmed.isEmpty) return;

    final serviceUuid = state.selectedServiceUuid;
    final writeUuid = state.selectedWriteCharUuid;
    if (serviceUuid == null || writeUuid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No writable GATT characteristic selected. Tap the GATT icon to pick one.'),
        ),
      );
      return;
    }

    final payload = _appendNewline ? '$trimmed\n' : trimmed;

    context.read<BleBloc>().add(
      BleSignalSent(
        serviceUuid: serviceUuid,
        characteristicUuid: writeUuid,
        notifyCharacteristicUuid: state.selectedNotifyCharUuid ?? writeUuid,
        message: payload,
      ),
    );
    _commandController.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openGattPicker(BuildContext context, BleState state) {
    final bloc = context.read<BleBloc>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          builder: (sheetContext, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Discovered GATT Services',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tap any characteristic to use it for Write (TX) or Notify (RX).',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: state.services.isEmpty
                        ? const Center(
                            child: Text(
                              'No GATT services discovered.',
                              style: TextStyle(color: AppTheme.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: state.services.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, index) {
                              final service = state.services[index];
                              return _GattServiceCard(
                                service: service,
                                selectedServiceUuid: state.selectedServiceUuid,
                                selectedWriteUuid: state.selectedWriteCharUuid,
                                selectedNotifyUuid: state.selectedNotifyCharUuid,
                                onSelectCharacteristic: (char) {
                                  bloc.add(
                                    BleCharacteristicSelected(
                                      serviceUuid: service.uuid,
                                      writeCharUuid: char.supportsWrite
                                          ? char.uuid
                                          : state.selectedWriteCharUuid,
                                      notifyCharUuid: char.supportsNotify
                                          ? char.uuid
                                          : state.selectedNotifyCharUuid,
                                    ),
                                  );
                                  Navigator.pop(sheetContext);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ESP32 BLE Control'),
        actions: [
          BlocBuilder<BleBloc, BleState>(
            builder: (context, state) {
              if (state.connectedDevice == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.account_tree_outlined),
                color: AppTheme.primary,
                tooltip: 'GATT Services & UUIDs',
                onPressed: () => _openGattPicker(context, state),
              );
            },
          ),
        ],
      ),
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
          if (state.messages.isNotEmpty) {
            _scrollToBottom();
          }
        },
        builder: (context, state) {
          final connected = state.connectedDevice;
          if (connected != null) {
            return _buildConnectedView(context, state, connected);
          }
          return _buildScannerView(context, state);
        },
      ),
    );
  }

  Widget _buildAdapterBanner(BleAdapterStatus status) {
    if (status == BleAdapterStatus.on || status == BleAdapterStatus.unknown) {
      return const SizedBox.shrink();
    }

    final isUnauthorized = status == BleAdapterStatus.unauthorized;
    final message = switch (status) {
      BleAdapterStatus.off => 'Bluetooth is turned OFF. Enable it to scan.',
      BleAdapterStatus.unauthorized =>
        'Bluetooth permission is denied. Enable it in Settings.',
      BleAdapterStatus.unavailable =>
        'Bluetooth Low Energy is unavailable on this device.',
      _ => '',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
            ),
          ),
          if (isUnauthorized)
            TextButton(
              onPressed: openAppSettings,
              child: const Text('Settings'),
            ),
        ],
      ),
    );
  }

  Widget _buildScannerView(BuildContext context, BleState state) {
    final devices = state.filteredDevices;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildAdapterBanner(state.adapterStatus),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          state.isScanning
                              ? Icons.radar_rounded
                              : Icons.bluetooth_searching_rounded,
                          color: AppTheme.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.isScanning
                                    ? 'Scanning Nearby Devices...'
                                    : state.isConnecting
                                        ? 'Connecting to ESP32...'
                                        : 'Ready to Scan',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Sorted strongest signal first (dBm)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (state.isScanning)
                      OutlinedButton.icon(
                        onPressed: () => context.read<BleBloc>().add(
                              const BleScanStopped(),
                            ),
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text('Stop Scan'),
                      )
                    else
                      FilledButton.icon(
                        onPressed: state.isConnecting
                            ? null
                            : () => context.read<BleBloc>().add(
                                  const BleScanStarted(),
                                ),
                        icon: state.isConnecting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.background,
                                ),
                              )
                            : const Icon(Icons.search_rounded),
                        label: Text(
                          state.isConnecting
                              ? 'Connecting...'
                              : 'Scan for ESP32',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _filterController,
              onChanged: (q) =>
                  context.read<BleBloc>().add(BleFilterChanged(q)),
              decoration: InputDecoration(
                hintText: 'Filter devices (e.g. ESP32)',
                prefixIcon: const Icon(Icons.filter_list_rounded),
                suffixIcon: state.filterQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _filterController.clear();
                          context
                              .read<BleBloc>()
                              .add(const BleFilterChanged(''));
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Discovered Devices',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${devices.length} shown',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: devices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bluetooth_disabled_rounded,
                            size: 52,
                            color: AppTheme.textSecondary.withValues(alpha: 0.45),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.devices.isEmpty
                                ? 'No BLE devices found yet'
                                : 'No devices match "${state.filterQuery}"',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap "Scan for ESP32" to discover nearby boards',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: devices.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final device = devices[index];
                        return _DeviceCard(
                          device: device,
                          isConnecting: state.isConnecting,
                          onConnect: () => context.read<BleBloc>().add(
                                BleConnectRequested(device),
                              ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectedView(
    BuildContext context,
    BleState state,
    BleDeviceEntity connected,
  ) {
    final shortWrite = state.selectedWriteCharUuid != null
        ? state.selectedWriteCharUuid!.substring(
            0,
            state.selectedWriteCharUuid!.length.clamp(0, 8),
          )
        : 'None';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.success.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.bluetooth_connected_rounded,
                            color: AppTheme.success,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                connected.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                state.isDiscoveringServices
                                    ? 'Discovering GATT services...'
                                    : state.isSubscribed
                                        ? 'Listening • TX: $shortWrite'
                                        : 'Connected • TX: $shortWrite',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.success,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.read<BleBloc>().add(
                                const BleDisconnectRequested(),
                              ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.error,
                          ),
                          child: const Text('Disconnect'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 38),
                            ),
                            onPressed: () => _openGattPicker(context, state),
                            icon: const Icon(
                              Icons.account_tree_outlined,
                              size: 16,
                            ),
                            label: Text(
                              'GATT (${state.services.length})',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 38),
                            ),
                            onPressed: state.selectedServiceUuid != null &&
                                    (state.selectedNotifyCharUuid ??
                                            state.selectedWriteCharUuid) !=
                                        null
                                ? () {
                                    context.read<BleBloc>().add(
                                      BleReadRequested(
                                        serviceUuid:
                                            state.selectedServiceUuid!,
                                        characteristicUuid:
                                            state.selectedNotifyCharUuid ??
                                                state.selectedWriteCharUuid!,
                                      ),
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: const Text(
                              'Read',
                              style: TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('\\n'),
                          selected: _appendNewline,
                          selectedColor:
                              AppTheme.primary.withValues(alpha: 0.2),
                          checkmarkColor: AppTheme.primary,
                          onSelected: (v) =>
                              setState(() => _appendNewline = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _quickCommands.map((cmd) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(cmd),
                      backgroundColor: AppTheme.surfaceAlt,
                      side: const BorderSide(color: AppTheme.border),
                      labelStyle: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      onPressed: () => _sendCommand(state, cmd),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  'Command & Response Log',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const Spacer(),
                if (state.messages.isNotEmpty)
                  TextButton(
                    onPressed: () => context.read<BleBloc>().add(
                          const BleLogCleared(),
                        ),
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Card(
                child: state.messages.isEmpty
                    ? const Center(
                        child: Text(
                          'Send a command (e.g. ON, OFF, STATUS)\nto see ESP32 responses here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(14),
                        itemCount: state.messages.length,
                        itemBuilder: (context, index) {
                          return _MessageBubble(
                            message: state.messages[index],
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commandController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (val) => _sendCommand(state, val),
                    decoration: const InputDecoration(
                      hintText: 'Type command (e.g. LED_ON)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 54,
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () =>
                        _sendCommand(state, _commandController.text),
                    child: const Icon(Icons.send_rounded),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GattServiceCard extends StatelessWidget {
  final BleGattServiceEntity service;
  final String? selectedServiceUuid;
  final String? selectedWriteUuid;
  final String? selectedNotifyUuid;
  final ValueChanged<BleGattCharacteristicEntity> onSelectCharacteristic;

  const _GattServiceCard({
    required this.service,
    required this.selectedServiceUuid,
    required this.selectedWriteUuid,
    required this.selectedNotifyUuid,
    required this.onSelectCharacteristic,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.surfaceAlt,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              service.isStandardSigService
                  ? 'Standard Service (${service.uuid})'
                  : 'Custom Service',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.primary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              service.uuid,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            ...service.characteristics.map((char) {
              final isSelected = selectedServiceUuid == service.uuid &&
                  (selectedWriteUuid == char.uuid ||
                      selectedNotifyUuid == char.uuid);

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelectCharacteristic(char),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? AppTheme.primary : AppTheme.border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        char.uuid,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          if (char.canRead) const _PropBadge('READ'),
                          if (char.supportsWrite) const _PropBadge('WRITE'),
                          if (char.supportsNotify) const _PropBadge('NOTIFY'),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _PropBadge extends StatelessWidget {
  final String label;

  const _PropBadge(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final BleDeviceEntity device;
  final bool isConnecting;
  final VoidCallback onConnect;

  const _DeviceCard({
    required this.device,
    required this.isConnecting,
    required this.onConnect,
  });

  Color get _signalColor {
    if (device.rssi >= -65) return AppTheme.success;
    if (device.rssi >= -85) return AppTheme.warning;
    return AppTheme.error;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.bluetooth_rounded, color: AppTheme.primary),
        ),
        title: Text(
          device.name,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        subtitle: Row(
          children: [
            Icon(
              Icons.signal_cellular_alt_rounded,
              size: 14,
              color: _signalColor,
            ),
            const SizedBox(width: 4),
            Text(
              '${device.rssi} dBm',
              style: TextStyle(fontSize: 12, color: _signalColor),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                device.id,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(86, 38),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          onPressed: isConnecting ? null : onConnect,
          child: const Text('Connect', style: TextStyle(fontSize: 13)),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final BleMessageEntity message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isSent = message.direction == BleMessageDirection.sent;
    final hh = message.timestamp.hour.toString().padLeft(2, '0');
    final mm = message.timestamp.minute.toString().padLeft(2, '0');
    final ss = message.timestamp.second.toString().padLeft(2, '0');

    return Align(
      alignment: isSent ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: isSent
              ? AppTheme.primary.withValues(alpha: 0.18)
              : AppTheme.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSent
                ? AppTheme.primary.withValues(alpha: 0.45)
                : AppTheme.success.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              isSent ? 'TX • $hh:$mm:$ss' : 'RX • $hh:$mm:$ss',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: isSent ? AppTheme.primary : AppTheme.success,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message.text,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
