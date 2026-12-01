import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/repositories/ble_repository.dart';
import 'ble_event.dart';
import 'ble_state.dart';

class BleBloc extends Bloc<BleEvent, BleState> {
  final BleRepository bleRepository;
  StreamSubscription<List<BleDeviceEntity>>? _scanSub;

  BleBloc({required this.bleRepository}) : super(const BleState()) {
    on<BleScanStarted>(_onScanStarted);
    on<BleDevicesUpdated>(_onDevicesUpdated);
    on<BleConnectRequested>(_onConnectRequested);
    on<BleDisconnectRequested>(_onDisconnectRequested);
    on<BleSignalSent>(_onSignalSent);
  }

  Future<void> _onScanStarted(
    BleScanStarted event,
    Emitter<BleState> emit,
  ) async {
    await _scanSub?.cancel();
    emit(state.copyWith(isScanning: true, devices: [], errorMessage: null));

    _scanSub = bleRepository.scanDevices().listen(
      (devices) => add(BleDevicesUpdated(devices)),
      onError: (e) {
        add(const BleDevicesUpdated([]));
      },
    );
  }

  void _onDevicesUpdated(BleDevicesUpdated event, Emitter<BleState> emit) {
    emit(state.copyWith(devices: event.devices, isScanning: false));
  }

  Future<void> _onConnectRequested(
    BleConnectRequested event,
    Emitter<BleState> emit,
  ) async {
    emit(state.copyWith(isConnecting: true, errorMessage: null));

    final result = await bleRepository.connect(event.device.id);
    result.fold(
      (failure) => emit(
        state.copyWith(isConnecting: false, errorMessage: failure.message),
      ),
      (_) => emit(
        state.copyWith(
          isConnecting: false,
          connectedDevice: event.device,
          statusMessage: 'Connected to ${event.device.name}',
        ),
      ),
    );
  }

  Future<void> _onDisconnectRequested(
    BleDisconnectRequested event,
    Emitter<BleState> emit,
  ) async {
    final device = state.connectedDevice;
    if (device == null) return;

    final result = await bleRepository.disconnect(device.id);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(
        state.copyWith(
          clearConnectedDevice: true,
          statusMessage: 'Disconnected',
        ),
      ),
    );
  }

  Future<void> _onSignalSent(
    BleSignalSent event,
    Emitter<BleState> emit,
  ) async {
    final device = state.connectedDevice;
    if (device == null) return;

    final result = await bleRepository.sendSignal(
      deviceId: device.id,
      serviceUuid: event.serviceUuid,
      characteristicUuid: event.characteristicUuid,
      message: event.message,
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(
        state.copyWith(statusMessage: 'Sent "${event.message}" to ${device.name}'),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _scanSub?.cancel();
    return super.close();
  }
}
