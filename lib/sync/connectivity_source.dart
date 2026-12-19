import 'package:connectivity_plus/connectivity_plus.dart';

abstract interface class ConnectivitySource {
  Future<bool> isOnline();
  Stream<bool> get onlineChanges;
}

class DeviceConnectivity implements ConnectivitySource {
  final _connectivity = Connectivity();

  bool _connected(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  @override
  Future<bool> isOnline() async =>
      _connected(await _connectivity.checkConnectivity());

  @override
  Stream<bool> get onlineChanges =>
      _connectivity.onConnectivityChanged.map(_connected).distinct();
}
