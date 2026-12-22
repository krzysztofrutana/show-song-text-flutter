import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'client_state.dart';

class ClientCubit extends Cubit<ClientState> {
  ClientCubit({
    required this._client,
    required this._prefs,
    this._reconnectDelays = defaultReconnectDelays,
  }) : super(const ClientConnectionState()) {
    final lastIp = _prefs.getString(PrefsKeys.lastServerIp);
    if (lastIp != null && lastIp.isNotEmpty) {
      emit(state.copyWith(ip: lastIp));
    }

    _disconnectSubscription = _client.disconnectStream.listen((_) {
      if (isClosed) return;
      // The running reconnect goes on with its next attempt.
      if (state.reconnecting) return;
      if (state.isConnected && _reconnectDelays.isNotEmpty) {
        _reconnect();
        return;
      }
      emit(
        state.copyWith(
          connectionStarted: false,
          isConnected: false,
          connectionError: true,
        ),
      );
    });
  }

  /// Pauses between attempts to get a lost connection back - about a
  /// minute in total, enough for a presenter's phone to rejoin the Wi-Fi.
  static const defaultReconnectDelays = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 3),
    Duration(seconds: 5),
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 10),
    Duration(seconds: 10),
    Duration(seconds: 15),
  ];

  final List<Duration> _reconnectDelays;

  /// Bumped by [stop] and every new reconnect - a running reconnect loop
  /// gives up when it no longer matches.
  int _reconnectRun = 0;

  /// The server of the current (or last) connection.
  String? _connectedIp;

  /// Tries to get a lost connection back before reporting an error, so an
  /// audience screen keeps its text through a short network drop.
  Future<void> _reconnect() async {
    final run = ++_reconnectRun;
    emit(
      state.copyWith(
        isConnected: false,
        connectionStarted: false,
        connectionError: false,
        reconnecting: true,
      ),
    );

    for (final delay in _reconnectDelays) {
      await Future<void>.delayed(delay);
      if (isClosed || run != _reconnectRun) return;
      try {
        await _client.connect(state.ip);
      } catch (_) {
        continue;
      }
      if (isClosed || run != _reconnectRun) return;
      // Until the server speaks, the screen keeps saying "reconnecting" -
      // otherwise it flickers with every attempt that is closed at once.
      final confirmed = await _client.confirmConnection();
      if (isClosed || run != _reconnectRun) return;
      if (confirmed && _client.isConnected) {
        emit(state.copyWith(isConnected: true, reconnecting: false));
        return;
      }
    }

    if (isClosed || run != _reconnectRun) return;
    emit(state.copyWith(reconnecting: false, connectionError: true));
  }

  final Client _client;
  final SharedPreferences _prefs;
  StreamSubscription<void>? _disconnectSubscription;

  Stream<dynamic> get dataStream => _client.dataStream;

  void setIp(String ip) {
    emit(state.copyWith(ip: ip.trim(), connectionError: false));
  }

  Future<void> startConnection() async {
    if (state.connectionStarted) return;
    final ip = state.ip;
    if (_client.isConnected && ip == _connectedIp) return;
    // Replaces a running reconnect.
    final run = ++_reconnectRun;
    if (ip.isEmpty) {
      emit(state.copyWith(connectionError: true, reconnecting: false));
      return;
    }

    emit(
      state.copyWith(
        connectionStarted: true,
        isConnected: false,
        connectionError: false,
        reconnecting: false,
      ),
    );
    await _client.stop();
    if (isClosed || run != _reconnectRun) return;
    try {
      await _client.connect(ip);
      if (_client.isConnected) {
        _connectedIp = ip;
        await _prefs.setString(PrefsKeys.lastServerIp, ip);
      }
    } catch (_) {
      // The error is reflected by [Client.connectionError].
    }

    if (isClosed || run != _reconnectRun) return;
    emit(
      state.copyWith(
        connectionStarted: false,
        isConnected: _client.isConnected,
        connectionError: _client.connectionError,
      ),
    );
  }

  Future<void> stop() async {
    _reconnectRun++;
    // Also when not connected yet - gives up a connection being opened.
    await _client.stop();
    if (isClosed) return;
    emit(const ClientConnectionState().copyWith(ip: state.ip));
  }

  @override
  Future<void> close() async {
    await _disconnectSubscription?.cancel();
    return super.close();
  }
}
