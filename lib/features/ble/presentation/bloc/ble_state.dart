import 'package:equatable/equatable.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/entities/ble_gatt_entity.dart';
import '../../domain/entities/ble_message_entity.dart';

class BleState extends Equatable {
  final BleAdapterStatus adapterStatus;
  final bool isScanning;
  final bool isConnecting;
  final bool isDiscoveringServices;
  final bool isSubscribed;
  final String filterQuery;
  final List<BleDeviceEntity> devices;
  final BleDeviceEntity? connectedDevice;
  final List<BleGattServiceEntity> services;
  final String? selectedServiceUuid;
  final String? selectedWriteCharUuid;
  final String? selectedNotifyCharUuid;
  final List<BleMessageEntity> messages;
  final String? statusMessage;
  final String? errorMessage;

  const BleState({
    this.adapterStatus = BleAdapterStatus.unknown,
    this.isScanning = false,
    this.isConnecting = false,
    this.isDiscoveringServices = false,
    this.isSubscribed = false,
    this.filterQuery = '',
    this.devices = const [],
    this.connectedDevice,
    this.services = const [],
    this.selectedServiceUuid,
    this.selectedWriteCharUuid,
    this.selectedNotifyCharUuid,
    this.messages = const [],
    this.statusMessage,
    this.errorMessage,
  });

  List<BleDeviceEntity> get filteredDevices {
    final q = filterQuery.trim().toLowerCase();
    if (q.isEmpty) return devices;
    return devices
        .where(
          (d) =>
              d.name.toLowerCase().contains(q) ||
              d.id.toLowerCase().contains(q),
        )
        .toList();
  }

  BleState copyWith({
    BleAdapterStatus? adapterStatus,
    bool? isScanning,
    bool? isConnecting,
    bool? isDiscoveringServices,
    bool? isSubscribed,
    String? filterQuery,
    List<BleDeviceEntity>? devices,
    BleDeviceEntity? connectedDevice,
    bool clearConnectedDevice = false,
    List<BleGattServiceEntity>? services,
    String? selectedServiceUuid,
    String? selectedWriteCharUuid,
    String? selectedNotifyCharUuid,
    bool clearSelectedGatt = false,
    List<BleMessageEntity>? messages,
    String? statusMessage,
    String? errorMessage,
  }) {
    return BleState(
      adapterStatus: adapterStatus ?? this.adapterStatus,
      isScanning: isScanning ?? this.isScanning,
      isConnecting: isConnecting ?? this.isConnecting,
      isDiscoveringServices:
          isDiscoveringServices ?? this.isDiscoveringServices,
      isSubscribed: isSubscribed ?? this.isSubscribed,
      filterQuery: filterQuery ?? this.filterQuery,
      devices: devices ?? this.devices,
      connectedDevice:
          clearConnectedDevice ? null : (connectedDevice ?? this.connectedDevice),
      services: services ?? this.services,
      selectedServiceUuid: clearSelectedGatt
          ? null
          : (selectedServiceUuid ?? this.selectedServiceUuid),
      selectedWriteCharUuid: clearSelectedGatt
          ? null
          : (selectedWriteCharUuid ?? this.selectedWriteCharUuid),
      selectedNotifyCharUuid: clearSelectedGatt
          ? null
          : (selectedNotifyCharUuid ?? this.selectedNotifyCharUuid),
      messages: messages ?? this.messages,
      statusMessage: statusMessage,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        adapterStatus,
        isScanning,
        isConnecting,
        isDiscoveringServices,
        isSubscribed,
        filterQuery,
        devices,
        connectedDevice,
        services,
        selectedServiceUuid,
        selectedWriteCharUuid,
        selectedNotifyCharUuid,
        messages,
        statusMessage,
        errorMessage,
      ];
}
