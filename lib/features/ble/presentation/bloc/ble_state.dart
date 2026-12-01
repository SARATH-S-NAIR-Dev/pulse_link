import 'package:equatable/equatable.dart';
import '../../domain/entities/ble_device_entity.dart';

class BleState extends Equatable {
  final bool isScanning;
  final bool isConnecting;
  final List<BleDeviceEntity> devices;
  final BleDeviceEntity? connectedDevice;
  final String? statusMessage;
  final String? errorMessage;

  const BleState({
    this.isScanning = false,
    this.isConnecting = false,
    this.devices = const [],
    this.connectedDevice,
    this.statusMessage,
    this.errorMessage,
  });

  BleState copyWith({
    bool? isScanning,
    bool? isConnecting,
    List<BleDeviceEntity>? devices,
    BleDeviceEntity? connectedDevice,
    bool clearConnectedDevice = false,
    String? statusMessage,
    String? errorMessage,
  }) {
    return BleState(
      isScanning: isScanning ?? this.isScanning,
      isConnecting: isConnecting ?? this.isConnecting,
      devices: devices ?? this.devices,
      connectedDevice:
          clearConnectedDevice ? null : (connectedDevice ?? this.connectedDevice),
      statusMessage: statusMessage,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        isScanning,
        isConnecting,
        devices,
        connectedDevice,
        statusMessage,
        errorMessage,
      ];
}
