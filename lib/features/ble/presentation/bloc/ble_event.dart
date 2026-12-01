import 'package:equatable/equatable.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/entities/ble_gatt_entity.dart';

sealed class BleEvent extends Equatable {
  const BleEvent();

  @override
  List<Object?> get props => [];
}

final class BleAdapterStateChanged extends BleEvent {
  final BleAdapterStatus status;

  const BleAdapterStateChanged(this.status);

  @override
  List<Object?> get props => [status];
}

final class BleScanStarted extends BleEvent {
  const BleScanStarted();
}

final class BleScanStopped extends BleEvent {
  const BleScanStopped();
}

final class BleScanFailed extends BleEvent {
  final String message;

  const BleScanFailed(this.message);

  @override
  List<Object?> get props => [message];
}

final class BleFilterChanged extends BleEvent {
  final String query;

  const BleFilterChanged(this.query);

  @override
  List<Object?> get props => [query];
}

final class BleDevicesUpdated extends BleEvent {
  final List<BleDeviceEntity> devices;

  const BleDevicesUpdated(this.devices);

  @override
  List<Object?> get props => [devices];
}

final class BleConnectRequested extends BleEvent {
  final BleDeviceEntity device;

  const BleConnectRequested(this.device);

  @override
  List<Object?> get props => [device];
}

final class BleDisconnectRequested extends BleEvent {
  const BleDisconnectRequested();
}

final class BleConnectionLost extends BleEvent {
  const BleConnectionLost();
}

final class BleCharacteristicSelected extends BleEvent {
  final String serviceUuid;
  final String? writeCharUuid;
  final String? notifyCharUuid;

  const BleCharacteristicSelected({
    required this.serviceUuid,
    this.writeCharUuid,
    this.notifyCharUuid,
  });

  @override
  List<Object?> get props => [serviceUuid, writeCharUuid, notifyCharUuid];
}

final class BleSubscribeRequested extends BleEvent {
  final String serviceUuid;
  final String characteristicUuid;

  const BleSubscribeRequested({
    required this.serviceUuid,
    required this.characteristicUuid,
  });

  @override
  List<Object?> get props => [serviceUuid, characteristicUuid];
}

final class BleSignalSent extends BleEvent {
  final String serviceUuid;
  final String characteristicUuid;
  final String? notifyCharacteristicUuid;
  final String message;

  const BleSignalSent({
    required this.serviceUuid,
    required this.characteristicUuid,
    this.notifyCharacteristicUuid,
    required this.message,
  });

  @override
  List<Object?> get props => [
        serviceUuid,
        characteristicUuid,
        notifyCharacteristicUuid,
        message,
      ];
}

final class BleReadRequested extends BleEvent {
  final String serviceUuid;
  final String characteristicUuid;

  const BleReadRequested({
    required this.serviceUuid,
    required this.characteristicUuid,
  });

  @override
  List<Object?> get props => [serviceUuid, characteristicUuid];
}

final class BleResponseReceived extends BleEvent {
  final String message;

  const BleResponseReceived(this.message);

  @override
  List<Object?> get props => [message];
}

final class BleLogCleared extends BleEvent {
  const BleLogCleared();
}
