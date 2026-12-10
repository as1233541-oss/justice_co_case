// Online / offline detection with connectivity_plus. NetworkStatus is a small
// interface so tests can replace it with a fake.
// Note: connectivity_plus reports whether a network is connected, not whether
// the internet is reachable; a failed sync handles that case.
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class NetworkStatus {
  Future<bool> get isOnline;
  Stream<bool> get onChanged;
}

class ConnectivityNetworkStatus implements NetworkStatus {
  final Connectivity _connectivity;

  ConnectivityNetworkStatus([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  bool _online(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Future<bool> get isOnline async =>
      _online(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get onChanged =>
      _connectivity.onConnectivityChanged.map(_online);
}

final networkStatusProvider =
    Provider<NetworkStatus>((ref) => ConnectivityNetworkStatus());

/// true while online. Emits the current state first, then every change.
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final status = ref.watch(networkStatusProvider);
  yield await status.isOnline;
  yield* status.onChanged;
});
