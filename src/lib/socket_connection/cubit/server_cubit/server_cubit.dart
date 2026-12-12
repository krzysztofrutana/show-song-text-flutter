import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/network_monitor.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_server.dart';

export 'package:pomocnik_wokalisty/socket_connection/services/socket_server.dart'
    show ServerError;

part 'server_state.dart';

class ServerCubit extends Cubit<ServerState> {
  ServerCubit({required this._server, required NetworkMonitor networkMonitor})
    : super(const ServerState()) {
    refreshIp();
    _subscription = _server.connectionStream.listen((event) {
      _updateState();
    });
    _connectivitySubscription = networkMonitor.changes.listen(
      (_) => refreshIp(),
    );
  }

  final Server _server;
  StreamSubscription<String>? _subscription;
  StreamSubscription<void>? _connectivitySubscription;

  Future<void> start() async {
    if (_server.serverStarted) return;
    // Pick up a network that appeared since the last refresh.
    await refreshIp();
    await _server.start();
    _updateState();
  }

  Future<void> stop() async {
    await _server.stop();
    _updateState();
  }

  void send(String message) {
    _server.send(message);
  }

  Future<void> refreshIp() async {
    try {
      await _server.init();
    } catch (_) {
      // Network info unavailable - keep the previous state.
    }
    _updateState();
  }

  void _updateState() {
    if (isClosed) return;
    emit(
      ServerState(
        serverStarted: _server.serverStarted,
        activeClientsCount: _server.activeClients.length,
        ip: _server.ip,
        error: _server.error,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _connectivitySubscription?.cancel();
    await _server.dispose();
    return super.close();
  }
}
