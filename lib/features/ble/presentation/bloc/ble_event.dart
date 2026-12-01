import 'package:equatable/equatable.dart';
import '../../domain/entities/ble_device_entity.dart';

sealed class BleEvent extends Equatable {
  const BleEvent();

  @override
  List<Object?> get props => [];
}

/// Start scanning for nearby BLE devices (like ESP32).
final class BleScanStarted extends BleEvent {
  const BleScanStarted();
}

/// Internal event fired whenever the scan stream finds devices.
final class BleDevicesUpdated extends BleEvent {
  final List<BleDeviceEntity> devices;

  const BleDevicesUpdated(this.devices);

  @override
  List<Object?> get props => [devices];
}

/// Connect to a chosen device.
final class BleConnectRequested extends BleEvent {
  final BleDeviceEntity device;

  const BleConnectRequested(this.device);

  @override
  List<Object?> get props => [device];
}

/// Disconnect from the currently connected device.
final class BleDisconnectRequested extends BleEvent {
  const BleDisconnectRequested();
}

/// Send a signal string (like "ON" or "OFF") to the connected ESP32.
final class BleSignalSent extends BleEvent {
  final String serviceUuid;
  final String characteristicUuid;
  final String message;

  const BleSignalSent({
    required this.serviceUuid,
    required this.characteristicUuid,
    required this.message,
  });

  @override
  List<Object?> get props => [serviceUuid, characteristicUuid, message];
}
