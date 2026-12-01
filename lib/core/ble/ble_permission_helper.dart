import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

/// Requests the Bluetooth permissions needed on Android and iOS.
class BlePermissionHelper {
  BlePermissionHelper._();

  static Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();

      return statuses.values.every((status) => status.isGranted);
    }

    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      return status.isGranted;
    }

    return true;
  }
}
