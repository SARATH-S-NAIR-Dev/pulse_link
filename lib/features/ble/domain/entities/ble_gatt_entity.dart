import 'package:equatable/equatable.dart';

enum BleAdapterStatus { unknown, on, off, unauthorized, unavailable }

class BleGattCharacteristicEntity extends Equatable {
  final String uuid;
  final String serviceUuid;
  final bool canRead;
  final bool canWrite;
  final bool canWriteWithoutResponse;
  final bool canNotify;
  final bool canIndicate;

  const BleGattCharacteristicEntity({
    required this.uuid,
    required this.serviceUuid,
    required this.canRead,
    required this.canWrite,
    required this.canWriteWithoutResponse,
    required this.canNotify,
    required this.canIndicate,
  });

  bool get supportsWrite => canWrite || canWriteWithoutResponse;
  bool get supportsNotify => canNotify || canIndicate;

  @override
  List<Object?> get props => [
        uuid,
        serviceUuid,
        canRead,
        canWrite,
        canWriteWithoutResponse,
        canNotify,
        canIndicate,
      ];
}

class BleGattServiceEntity extends Equatable {
  final String uuid;
  final List<BleGattCharacteristicEntity> characteristics;

  const BleGattServiceEntity({
    required this.uuid,
    required this.characteristics,
  });

  /// Standard Bluetooth SIG 16-bit services (e.g. 1800 Generic Access, 1801 Generic Attribute).
  bool get isStandardSigService => uuid.trim().length <= 8;

  @override
  List<Object?> get props => [uuid, characteristics];
}
