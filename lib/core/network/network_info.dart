import 'package:connectivity_plus/connectivity_plus.dart';

/// Contract to check if the phone has a network connection.
abstract interface class NetworkInfo {
  Future<bool> get isConnected;
}

class NetworkInfoImpl implements NetworkInfo {
  final Connectivity _connectivity;

  const NetworkInfoImpl(this._connectivity);

  @override
  Future<bool> get isConnected async {
    final results = await _connectivity.checkConnectivity();
    // Connected if the list is not empty and does NOT say "none"
    return results.isNotEmpty && !results.contains(ConnectivityResult.none);
  }
}
