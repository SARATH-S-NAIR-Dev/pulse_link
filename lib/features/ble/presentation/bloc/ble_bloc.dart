import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/ble_device_entity.dart';
import '../../domain/entities/ble_gatt_entity.dart';
import '../../domain/entities/ble_message_entity.dart';
import '../../domain/repositories/ble_repository.dart';
import 'ble_event.dart';
import 'ble_state.dart';

class BleBloc extends Bloc<BleEvent, BleState> {
  final BleRepository bleRepository;
  StreamSubscription<BleAdapterStatus>? _adapterSub;
  StreamSubscription<List<BleDeviceEntity>>? _scanSub;
  StreamSubscription<bool>? _connectionSub;
  StreamSubscription<String>? _notifySub;

  BleBloc({required this.bleRepository}) : super(const BleState()) {
    on<BleAdapterStateChanged>(_onAdapterStateChanged);
    on<BleScanStarted>(_onScanStarted);
    on<BleScanStopped>(_onScanStopped);
    on<BleScanFailed>(_onScanFailed);
    on<BleFilterChanged>(_onFilterChanged);
    on<BleDevicesUpdated>(_onDevicesUpdated);
    on<BleConnectRequested>(_onConnectRequested);
    on<BleDisconnectRequested>(_onDisconnectRequested);
    on<BleConnectionLost>(_onConnectionLost);
    on<BleCharacteristicSelected>(_onCharacteristicSelected);
    on<BleSubscribeRequested>(_onSubscribeRequested);
    on<BleSignalSent>(_onSignalSent);
    on<BleReadRequested>(_onReadRequested);
    on<BleResponseReceived>(_onResponseReceived);
    on<BleLogCleared>(_onLogCleared);

    _adapterSub = bleRepository.watchAdapterState().listen(
      (status) => add(BleAdapterStateChanged(status)),
    );
  }

  void _onAdapterStateChanged(
    BleAdapterStateChanged event,
    Emitter<BleState> emit,
  ) {
    emit(state.copyWith(adapterStatus: event.status));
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
        add(BleScanFailed(e.toString().replaceFirst('Exception: ', '')));
      },
      onDone: () {
        if (state.isScanning) {
          add(BleDevicesUpdated(state.devices));
        }
      },
    );
  }

  void _onScanFailed(BleScanFailed event, Emitter<BleState> emit) {
    emit(state.copyWith(isScanning: false, errorMessage: event.message));
  }

  Future<void> _onScanStopped(
    BleScanStopped event,
    Emitter<BleState> emit,
  ) async {
    await _scanSub?.cancel();
    _scanSub = null;
    await bleRepository.stopScan();
    emit(state.copyWith(isScanning: false));
  }

  void _onFilterChanged(BleFilterChanged event, Emitter<BleState> emit) {
    emit(state.copyWith(filterQuery: event.query));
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
    if (result.isLeft()) {
      result.fold(
        (failure) => emit(
          state.copyWith(isConnecting: false, errorMessage: failure.message),
        ),
        (_) {},
      );
      return;
    }

    await _connectionSub?.cancel();
    bool sawConnected = false;
    _connectionSub = bleRepository
        .watchConnectionState(event.device.id)
        .listen((connected) {
      if (connected) {
        sawConnected = true;
      } else if (sawConnected) {
        add(const BleConnectionLost());
      }
    });

    emit(
      state.copyWith(
        isConnecting: false,
        isDiscoveringServices: true,
        isSubscribed: false,
        connectedDevice: event.device,
        services: const [],
        clearSelectedGatt: true,
        messages: const [],
        statusMessage: 'Connected to ${event.device.name}',
      ),
    );

    final servicesResult = await bleRepository.discoverServices(event.device.id);
    servicesResult.fold(
      (failure) => emit(
        state.copyWith(
          isDiscoveringServices: false,
          errorMessage: failure.message,
        ),
      ),
      (services) {
        final preferred = _pickBestGattPair(services);
        emit(
          state.copyWith(
            isDiscoveringServices: false,
            services: services,
            selectedServiceUuid: preferred.$1,
            selectedWriteCharUuid: preferred.$2,
            selectedNotifyCharUuid: preferred.$3,
          ),
        );

        if (preferred.$1 != null && preferred.$3 != null) {
          add(
            BleSubscribeRequested(
              serviceUuid: preferred.$1!,
              characteristicUuid: preferred.$3!,
            ),
          );
        }
      },
    );
  }

  /// Prefers custom 128-bit services (e.g. ESP32 / Nordic UART) over standard 16-bit SIG services.
  (String?, String?, String?) _pickBestGattPair(
    List<BleGattServiceEntity> services,
  ) {
    final sorted = [...services]
      ..sort((a, b) {
        if (a.isStandardSigService == b.isStandardSigService) return 0;
        return a.isStandardSigService ? 1 : -1;
      });

    for (final service in sorted) {
      final writeChar = service.characteristics
          .where((c) => c.supportsWrite)
          .firstOrNull;
      final notifyChar = service.characteristics
          .where((c) => c.supportsNotify)
          .firstOrNull;

      if (writeChar != null || notifyChar != null) {
        return (service.uuid, writeChar?.uuid, notifyChar?.uuid);
      }
    }
    return (null, null, null);
  }

  Future<void> _onDisconnectRequested(
    BleDisconnectRequested event,
    Emitter<BleState> emit,
  ) async {
    final device = state.connectedDevice;
    if (device == null) return;

    await _notifySub?.cancel();
    _notifySub = null;
    await _connectionSub?.cancel();
    _connectionSub = null;

    final result = await bleRepository.disconnect(device.id);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(
        state.copyWith(
          clearConnectedDevice: true,
          clearSelectedGatt: true,
          services: const [],
          isSubscribed: false,
          messages: const [],
          statusMessage: 'Disconnected',
        ),
      ),
    );
  }

  Future<void> _onConnectionLost(
    BleConnectionLost event,
    Emitter<BleState> emit,
  ) async {
    await _notifySub?.cancel();
    _notifySub = null;
    await _connectionSub?.cancel();
    _connectionSub = null;

    emit(
      state.copyWith(
        clearConnectedDevice: true,
        clearSelectedGatt: true,
        services: const [],
        isSubscribed: false,
        errorMessage: 'ESP32 disconnected unexpectedly.',
      ),
    );
  }

  Future<void> _onCharacteristicSelected(
    BleCharacteristicSelected event,
    Emitter<BleState> emit,
  ) async {
    emit(
      state.copyWith(
        selectedServiceUuid: event.serviceUuid,
        selectedWriteCharUuid: event.writeCharUuid,
        selectedNotifyCharUuid: event.notifyCharUuid,
        isSubscribed: false,
      ),
    );

    if (event.notifyCharUuid != null) {
      add(
        BleSubscribeRequested(
          serviceUuid: event.serviceUuid,
          characteristicUuid: event.notifyCharUuid!,
        ),
      );
    }
  }

  Future<void> _onSubscribeRequested(
    BleSubscribeRequested event,
    Emitter<BleState> emit,
  ) async {
    final device = state.connectedDevice;
    if (device == null) return;

    await _notifySub?.cancel();
    _notifySub = bleRepository
        .subscribeToResponses(
          deviceId: device.id,
          serviceUuid: event.serviceUuid,
          characteristicUuid: event.characteristicUuid,
        )
        .listen(
          (message) => add(BleResponseReceived(message)),
          onError: (_) {},
        );

    emit(state.copyWith(isSubscribed: true));
  }

  Future<void> _onSignalSent(
    BleSignalSent event,
    Emitter<BleState> emit,
  ) async {
    final device = state.connectedDevice;
    if (device == null || event.message.trim().isEmpty) return;

    final command = event.message;

    if (!state.isSubscribed) {
      add(
        BleSubscribeRequested(
          serviceUuid: event.serviceUuid,
          characteristicUuid:
              event.notifyCharacteristicUuid ?? event.characteristicUuid,
        ),
      );
    }

    emit(
      state.copyWith(
        messages: [
          ...state.messages,
          BleMessageEntity(
            text: command.trimRight(),
            direction: BleMessageDirection.sent,
            timestamp: DateTime.now(),
          ),
        ],
      ),
    );

    final result = await bleRepository.sendSignal(
      deviceId: device.id,
      serviceUuid: event.serviceUuid,
      characteristicUuid: event.characteristicUuid,
      message: command,
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (immediateResponse) {
        if (immediateResponse != null && immediateResponse.isNotEmpty) {
          emit(
            state.copyWith(
              messages: [
                ...state.messages,
                BleMessageEntity(
                  text: immediateResponse,
                  direction: BleMessageDirection.received,
                  timestamp: DateTime.now(),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  Future<void> _onReadRequested(
    BleReadRequested event,
    Emitter<BleState> emit,
  ) async {
    final device = state.connectedDevice;
    if (device == null) return;

    final result = await bleRepository.readCharacteristic(
      deviceId: device.id,
      serviceUuid: event.serviceUuid,
      characteristicUuid: event.characteristicUuid,
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (value) {
        if (value != null && value.isNotEmpty) {
          emit(
            state.copyWith(
              messages: [
                ...state.messages,
                BleMessageEntity(
                  text: value,
                  direction: BleMessageDirection.received,
                  timestamp: DateTime.now(),
                ),
              ],
            ),
          );
        } else {
          emit(state.copyWith(statusMessage: 'Characteristic returned empty'));
        }
      },
    );
  }

  void _onResponseReceived(
    BleResponseReceived event,
    Emitter<BleState> emit,
  ) {
    emit(
      state.copyWith(
        messages: [
          ...state.messages,
          BleMessageEntity(
            text: event.message,
            direction: BleMessageDirection.received,
            timestamp: DateTime.now(),
          ),
        ],
      ),
    );
  }

  void _onLogCleared(BleLogCleared event, Emitter<BleState> emit) {
    emit(state.copyWith(messages: const []));
  }

  @override
  Future<void> close() async {
    await _adapterSub?.cancel();
    await _scanSub?.cancel();
    await _connectionSub?.cancel();
    await _notifySub?.cancel();
    return super.close();
  }
}
