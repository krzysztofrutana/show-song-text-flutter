import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:encoder/encoder.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_constants.dart';

/// The server sent nothing (not even a heartbeat) for too long.
class ConnectionTimeoutException implements Exception {
  const ConnectionTimeoutException();

  @override
  String toString() => 'ConnectionTimeoutException: no data received';
}

class Client {
  Client({Duration? watchdogTimeout, this.port = SocketConstants.defaultPort})
    : _watchdogTimeout =
          watchdogTimeout ?? SocketConstants.clientWatchdogTimeout;

  /// Server port. Only tests override it.
  final int port;

  Socket? _socket;
  StreamSubscription<String>? _socketSubscription;
  Timer? _watchdogTimer;
  final Duration _watchdogTimeout;
  bool isConnected = false;
  bool connectionError = false;

  final _dataController = StreamController<String>.broadcast();
  Stream<String> get dataStream => _dataController.stream;

  /// Emits `false` whenever an established connection is lost unexpectedly
  /// (remote closed, socket error or watchdog timeout). It does not emit when
  /// the connection is closed with [stop].
  final _disconnectController = StreamController<void>.broadcast();
  Stream<void> get disconnectStream => _disconnectController.stream;

  Future<void> connect(String ip) async {
    connectionError = false;
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: SocketConstants.connectTimeout,
      );
      _socket = socket;

      _socketSubscription = socket
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) {
              _resetWatchdog();
              try {
                final decoded = Encoder.decodeString(line);
                if (decoded == SocketConstants.heartbeatMessage) return;
              } catch (_) {}
              if (!_dataController.isClosed) {
                _dataController.add(line);
              }
            },
            onError: (Object e) {
              if (!_dataController.isClosed) {
                _dataController.addError(e);
              }
              _handleConnectionLost();
            },
            onDone: _handleConnectionLost,
            cancelOnError: true,
          );
      isConnected = true;
      connectionError = false;
      _resetWatchdog();
    } catch (exception) {
      isConnected = false;
      connectionError = true;
      rethrow;
    }
  }

  void _handleConnectionLost() {
    if (_socket == null) return;

    _cancelWatchdog();
    _socketSubscription?.cancel();
    _socketSubscription = null;
    _socket?.destroy();
    _socket = null;
    isConnected = false;
    connectionError = true;

    if (!_disconnectController.isClosed) {
      _disconnectController.add(null);
    }
  }

  void _resetWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(_watchdogTimeout, () {
      _watchdogTimer = null;
      if (!_dataController.isClosed) {
        _dataController.addError(const ConnectionTimeoutException());
      }
      _handleConnectionLost();
    });
  }

  void _cancelWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
  }

  void send(Uint8List data) {
    if (isConnected && _socket != null) {
      _socket?.add(data);
    }
  }

  Future<void> stop() async {
    _cancelWatchdog();
    // Cancel first so that closing the socket is not reported as a lost
    // connection.
    await _socketSubscription?.cancel();
    _socketSubscription = null;
    final socket = _socket;
    _socket = null;
    try {
      await socket?.close();
    } catch (_) {}
    socket?.destroy();
    isConnected = false;
    connectionError = false;
  }

  void dispose() {
    _cancelWatchdog();
    _socketSubscription?.cancel();
    _socket?.destroy();
    _socket = null;
    _dataController.close();
    _disconnectController.close();
  }
}
