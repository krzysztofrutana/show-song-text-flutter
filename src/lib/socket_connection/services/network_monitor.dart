import 'package:connectivity_plus/connectivity_plus.dart';

/// Tells when the device's network connection changes (e.g. another Wi-Fi),
/// so the server can move to the new address.
class NetworkMonitor {
  Stream<void> get changes => Connectivity().onConnectivityChanged.map((_) {});
}
