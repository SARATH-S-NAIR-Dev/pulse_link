import 'dart:convert';
import 'dart:io';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/ble/ble_permission_helper.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/entities/ble_gatt_entity.dart';
import '../../domain/repositories/ble_repository.dart';

class BleRepositoryImpl implements BleRepository {
  @override
  Stream<BleAdapterStatus> watchAdapterState() {
    return FlutterBluePlus.adapterState.map((state) {
      return switch (state) {
        BluetoothAdapterState.on => BleAdapterStatus.on,
        BluetoothAdapterState.off => BleAdapterStatus.off,
        BluetoothAdapterState.unauthorized => BleAdapterStatus.unauthorized,
        BluetoothAdapterState.unavailable => BleAdapterStatus.unavailable,
        _ => BleAdapterStatus.unknown,
      };
    });
  }

  @override
  Stream<bool> watchConnectionState(String deviceId) {
    final device = BluetoothDevice.fromId(deviceId);
    return device.connectionState.map(
      (state) => state == BluetoothConnectionState.connected,
    );
  }

  @override
  Stream<List<BleDeviceEntity>> scanDevices() async* {
    final granted = await BlePermissionHelper.requestPermissions();
    if (!granted) {
      throw Exception('Bluetooth permissions were denied.');
    }

    await FlutterBluePlus.startScan(timeout: const Duration(seconds: 12));

    yield* FlutterBluePlus.scanResults.map((results) {
      final devices = results
          .where((r) => r.device.platformName.isNotEmpty)
          .map(
            (r) => BleDeviceEntity(
              id: r.device.remoteId.str,
              name: r.device.platformName,
              rssi: r.rssi,
            ),
          )
          .toList()
        ..sort((a, b) => b.rssi.compareTo(a.rssi));
      return devices;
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
      await device.connect(timeout: const Duration(seconds: 12));

      // Request larger MTU on Android so longer JSON/text commands aren't truncated at 20 bytes.
      if (Platform.isAndroid) {
        try {
          await device.requestMtu(512);
        } catch (_) {
          // Ignore if peripheral rejects MTU negotiation
        }
      }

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
  Future<Either<Failure, List<BleGattServiceEntity>>> discoverServices(
    String deviceId,
  ) async {
    try {
      final device = BluetoothDevice.fromId(deviceId);
      final services = await device.discoverServices();

      final mapped = services.map((s) {
        return BleGattServiceEntity(
          uuid: s.uuid.str,
          characteristics: s.characteristics.map((c) {
            return BleGattCharacteristicEntity(
              uuid: c.uuid.str,
              serviceUuid: s.uuid.str,
              canRead: c.properties.read,
              canWrite: c.properties.write,
              canWriteWithoutResponse: c.properties.writeWithoutResponse,
              canNotify: c.properties.notify,
              canIndicate: c.properties.indicate,
            );
          }).toList(),
        );
      }).toList();

      return Right(mapped);
    } catch (e) {
      return Left(BleFailure('Failed to discover GATT services: $e'));
    }
  }

  Future<BluetoothCharacteristic> _findCharacteristic({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
  }) async {
    final device = BluetoothDevice.fromId(deviceId);
    final services = await device.discoverServices();

    final targetService = services.firstWhere(
      (s) => s.uuid.str.toLowerCase() == serviceUuid.toLowerCase(),
      orElse: () => throw Exception('Service $serviceUuid not found'),
    );

    return targetService.characteristics.firstWhere(
      (c) => c.uuid.str.toLowerCase() == characteristicUuid.toLowerCase(),
      orElse: () =>
          throw Exception('Characteristic $characteristicUuid not found'),
    );
  }

  @override
  Future<Either<Failure, String?>> readCharacteristic({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
  }) async {
    try {
      final targetChar = await _findCharacteristic(
        deviceId: deviceId,
        serviceUuid: serviceUuid,
        characteristicUuid: characteristicUuid,
      );

      if (!targetChar.properties.read) {
        return const Left(
          BleFailure('Selected characteristic does not support Read.'),
        );
      }

      final bytes = await targetChar.read();
      if (bytes.isEmpty) return const Right(null);
      return Right(utf8.decode(bytes, allowMalformed: true));
    } catch (e) {
      return Left(BleFailure('Failed to read characteristic: $e'));
    }
  }

  @override
  Future<Either<Failure, String?>> sendSignal({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
    required String message,
  }) async {
    try {
      final targetChar = await _findCharacteristic(
        deviceId: deviceId,
        serviceUuid: serviceUuid,
        characteristicUuid: characteristicUuid,
      );

      final withoutResponse =
          !targetChar.properties.write &&
          targetChar.properties.writeWithoutResponse;

      await targetChar.write(
        utf8.encode(message),
        withoutResponse: withoutResponse,
      );

      if (!targetChar.properties.notify &&
          !targetChar.properties.indicate &&
          targetChar.properties.read) {
        final bytes = await targetChar.read();
        if (bytes.isNotEmpty) {
          return Right(utf8.decode(bytes, allowMalformed: true));
        }
      }

      return const Right(null);
    } catch (e) {
      return Left(BleFailure('Failed to send command: $e'));
    }
  }

  @override
  Stream<String> subscribeToResponses({
    required String deviceId,
    required String serviceUuid,
    required String characteristicUuid,
  }) async* {
    final targetChar = await _findCharacteristic(
      deviceId: deviceId,
      serviceUuid: serviceUuid,
      characteristicUuid: characteristicUuid,
    );

    if (targetChar.properties.notify || targetChar.properties.indicate) {
      if (!targetChar.isNotifying) {
        await targetChar.setNotifyValue(true);
      }
      yield* targetChar.onValueReceived
          .where((bytes) => bytes.isNotEmpty)
          .map((bytes) => utf8.decode(bytes, allowMalformed: true));
    }
  }
}
