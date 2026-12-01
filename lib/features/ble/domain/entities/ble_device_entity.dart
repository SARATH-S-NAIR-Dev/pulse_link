import 'package:equatable/equatable.dart';

/// Simple representation of a nearby Bluetooth device (like your ESP32).
class BleDeviceEntity extends Equatable {
  final String id;
  final String name;
  final int rssi; // Signal strength (closer to 0 = stronger signal)

  const BleDeviceEntity({
    required this.id,
    required this.name,
    required this.rssi,
  });

  @override
  List<Object?> get props => [id, name, rssi];
}
