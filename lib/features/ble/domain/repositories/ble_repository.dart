import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../entities/ble_device_entity.dart';

/// Simple contract for scanning, connecting, and sending signals over BLE.
abstract interface class BleRepository {
  /// Scans for nearby BLE devices and streams the updated list.
  Stream<List<BleDeviceEntity>> scanDevices();

  /// Stops scanning for devices.
  Future<Either<Failure, void>> stopScan();

  /// Connects to a device by its ID (for example, your ESP32).
  Future<Either<Failure, void>> connect(String deviceId);

  /// Disconnects from a connected device.
  Future<Either<Failure, void>> disconnect(String deviceId);

  /// Sends a text/signal (like "ON" or "OFF") to a BLE characteristic.
  Future<Either<Failure, void>> sendSignal({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
    required String message,
  });
}
