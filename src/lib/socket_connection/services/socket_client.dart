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
  Client({
    Duration? watchdogTimeout,
    this._fastWatchdogTimeout = SocketConstants.clientFastWatchdogTimeout,
    this.port = SocketConstants.defaultPort,
  }) : _watchdogTimeout =
           watchdogTimeout ?? SocketConstants.clientWatchdogTimeout;

  /// Server port. Only tests override it.
  final int port;

  Socket? _socket;
  StreamSubscription<String>? _socketSubscription;
  Timer? _watchdogTimer;
  final Duration _watchdogTimeout;
  final Duration _fastWatchdogTimeout;

  /// Completes with the first data of the current connection (`true`) or
  /// when it is lost before that (`false`).
  Completer<bool> _firstData = Completer();

  /// Time since the last heartbeat of the current connection.
  Stopwatch? _sinceHeartbeat;

  /// The server at [_heartbeatIp] sends heartbeats often. Remembered for the
  /// next connection to it - after a lost network the first one may be dead.
  bool _fastHeartbeat = false;
  String? _heartbeatIp;

  /// Bumped by [connect], [stop] and [dispose] - a connection that opens
  /// after that is not wanted any more and gets closed.
  int _attempt = 0;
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
    final attempt = ++_attempt;
    connectionError = false;
    try {
      final socket = await Socket.connect(
        ip,
        port,
        timeout: SocketConstants.connectTimeout,
      );
      if (attempt != _attempt) {
        socket.destroy();
        return;
      }
      _socket = socket;
      _firstData = Completer();
      _sinceHeartbeat = null;
      if (ip != _heartbeatIp) _fastHeartbeat = false;
      _heartbeatIp = ip;
      // Write errors are reported here too; the lost connection itself is
      // noticed by the listener below.
      unawaited(socket.done.catchError((_) => socket));

      _socketSubscription = socket
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(
            (line) {
              if (!_firstData.isCompleted) _firstData.complete(true);
              var isHeartbeat = false;
              try {
                isHeartbeat =
                    Encoder.decodeString(line) ==
                    SocketConstants.heartbeatMessage;
              } catch (_) {}
              if (isHeartbeat) _onHeartbeat(socket, line);
              _resetWatchdog();
              if (isHeartbeat) return;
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
      if (attempt != _attempt) return;
      isConnected = false;
      connectionError = true;
      rethrow;
    }
  }

  /// Answers, so the server knows this client is still there, and learns how
  /// often the server sends heartbeats.
  void _onHeartbeat(Socket socket, String line) {
    final sinceLast = _sinceHeartbeat?.elapsed;
    if (sinceLast != null) {
      _fastHeartbeat = sinceLast < _fastWatchdogTimeout;
    }
    _sinceHeartbeat = Stopwatch()..start();
    try {
      socket.writeln(line);
    } catch (_) {
      // The socket is closing - the listener reports it.
    }
  }

  /// Whether the server really talks to this client. An opened socket alone
  /// is not enough - something else may accept it and close it at once.
  Future<bool> confirmConnection() => _firstData.future.timeout(
    SocketConstants.firstDataTimeout,
    onTimeout: () => isConnected,
  );

  void _handleConnectionLost() {
    if (_socket == null) return;
    if (!_firstData.isCompleted) _firstData.complete(false);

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
    final timeout = _fastHeartbeat ? _fastWatchdogTimeout : _watchdogTimeout;
    _watchdogTimer = Timer(timeout, () {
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
    _attempt++;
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
    if (!_firstData.isCompleted) _firstData.complete(false);
    isConnected = false;
    connectionError = false;
  }

  void dispose() {
    _attempt++;
    _cancelWatchdog();
    _socketSubscription?.cancel();
    _socket?.destroy();
    _socket = null;
    _dataController.close();
    _disconnectController.close();
  }
}
