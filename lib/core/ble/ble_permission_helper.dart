import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

/// Requests the Bluetooth permissions needed on Android and iOS.
class BlePermissionHelper {
  BlePermissionHelper._();

  static Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      final scanStatus = await Permission.bluetoothScan.request();
      final connectStatus = await Permission.bluetoothConnect.request();

      if (scanStatus.isGranted && connectStatus.isGranted) {
        return true;
      }

      // Fallback for Android 11 and below where Location is required for BLE scan.
      final locationStatus = await Permission.locationWhenInUse.request();
      return locationStatus.isGranted;
    }

    if (Platform.isIOS) {
      final status = await Permission.bluetooth.request();
      return status.isGranted || status.isLimited;
    }

    return true;
  }
}
