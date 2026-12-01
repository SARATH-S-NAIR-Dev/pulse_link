import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../entities/ble_device_entity.dart';
import '../entities/ble_gatt_entity.dart';

/// Contract for scanning, connecting, discovering GATT services, and
/// sending/receiving commands over BLE.
abstract interface class BleRepository {
  /// Streams the phone's Bluetooth adapter state (ON, OFF, Unauthorized, etc.).
  Stream<BleAdapterStatus> watchAdapterState();

  /// Streams whether [deviceId] is currently connected.
  Stream<bool> watchConnectionState(String deviceId);

  /// Scans for nearby BLE devices and streams the updated list sorted by RSSI.
  Stream<List<BleDeviceEntity>> scanDevices();

  /// Stops scanning for devices.
  Future<Either<Failure, void>> stopScan();

  /// Connects to a device by its ID (for example, your ESP32).
  Future<Either<Failure, void>> connect(String deviceId);

  /// Disconnects from a connected device.
  Future<Either<Failure, void>> disconnect(String deviceId);

  /// Discovers all GATT services and characteristics on [deviceId].
  Future<Either<Failure, List<BleGattServiceEntity>>> discoverServices(
    String deviceId,
  );

  /// Reads the current value from a readable BLE characteristic.
  Future<Either<Failure, String?>> readCharacteristic({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
  });

  /// Sends a command/signal (like "ON" or "OFF") to a BLE characteristic.
  /// Returns an immediate read response if the characteristic supports read without notify.
  Future<Either<Failure, String?>> sendSignal({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
    required String message,
  });

  /// Subscribes to notifications/indications from an ESP32 characteristic.
  Stream<String> subscribeToResponses({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
  });
}
