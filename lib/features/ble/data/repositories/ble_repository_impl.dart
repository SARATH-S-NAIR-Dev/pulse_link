import 'dart:convert';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/ble/ble_permission_helper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/repositories/ble_repository.dart';

class BleRepositoryImpl implements BleRepository {
  @override
  Stream<List<BleDeviceEntity>> scanDevices() async* {
    final granted = await BlePermissionHelper.requestPermissions();
    if (!granted) {
      throw Exception('Bluetooth permissions were denied.');
    }

    // Start scanning for 10 seconds
    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 10));

    // Convert FlutterBluePlus ScanResults into our clean BleDeviceEntity list
    yield* FlutterBluePlus.scanResults.map((results) {
      return results
          .where((r) => r.device.platformName.isNotEmpty)
          .map(
            (r) => BleDeviceEntity(
              id: r.device.remoteId.str,
              name: r.device.platformName,
              rssi: r.rssi,
            ),
          )
          .toList();
    });
  }

  @override
  Future<Either<Failure, void>> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
      return const Right(null);
    } catch (e) {
      return Left(BleFailure('Failed to stop scan: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> connect(String deviceId) async {
    try {
      await FlutterBluePlus.stopScan();
      final device = BluetoothDevice.fromId(deviceId);
      await device.connect(timeout: const Duration(seconds: 10));
      return const Right(null);
    } catch (e) {
      return Left(BleFailure('Could not connect to device: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> disconnect(String deviceId) async {
    try {
      final device = BluetoothDevice.fromId(deviceId);
      await device.disconnect();
      return const Right(null);
    } catch (e) {
      return Left(BleFailure('Failed to disconnect: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> sendSignal({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
    required String message,
  }) async {
    try {
      final device = BluetoothDevice.fromId(deviceId);

      // 1. Discover all services & characteristics on the ESP32
      final services = await device.discoverServices();

      // 2. Find the matching service UUID
      final targetService = services.firstWhere(
        (s) => s.uuid.str.toLowerCase() == serviceUuid.toLowerCase(),
        orElse: () => throw Exception('Service $serviceUuid not found'),
      );

      // 3. Find the matching characteristic UUID
      final targetChar = targetService.characteristics.firstWhere(
        (c) => c.uuid.str.toLowerCase() == characteristicUuid.toLowerCase(),
        orElse: () =>
            throw Exception('Characteristic $characteristicUuid not found'),
      );

      // 4. Convert text (e.g. "ON") to UTF-8 bytes and write it to the ESP32
      await targetChar.write(utf8.encode(message));
      return const Right(null);
    } catch (e) {
      return Left(BleFailure('Failed to send signal: $e'));
    }
  }
}
