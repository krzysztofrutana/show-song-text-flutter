import 'dart:async';
import 'dart:io';

import 'package:encoder/encoder.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_constants.dart';

class Server {
  Server({Duration? heartbeatInterval})
    : _heartbeatInterval =
          heartbeatInterval ?? SocketConstants.heartbeatInterval;

  ServerSocket? _server;
  Timer? _heartbeatTimer;
  final Duration _heartbeatInterval;
  final info = NetworkInfo();
  String? ip;
  String? _lastSentMessage;
  final List<Socket> _activeClients = [];
  List<Socket> get activeClients => List.unmodifiable(_activeClients);
  bool serverStarted = false;

  final _connectionController = StreamController<String>.broadcast();
  Stream<String> get connectionStream => _connectionController.stream;

  String? _boundIp;

  /// Refreshes the Wi-Fi IP. When the server is running and the address has
  /// changed (e.g. another network), the server is re-bound to the new one -
  /// otherwise the QR code would show an address nobody listens on.
  Future<void> init() async {
    final newIp = await info.getWifiIP();
    if (serverStarted && newIp != _boundIp) {
      // Keep the current text, so reconnecting clients get it right away.
      final lastMessage = _lastSentMessage;
      await stop();
      ip = newIp;
      if (newIp != null) {
        await start();
        _lastSentMessage = lastMessage;
      }
      return;
    }
    ip = newIp;
  }

  Future<void> start() async {
    ip ??= await info.getWifiIP();

    if (ip == null) return;

    try {
      _server = await ServerSocket.bind(ip, SocketConstants.defaultPort);

      _server?.listen((client) {
        handleConnection(client);
      });

      _boundIp = ip;
      serverStarted = true;
      _startHeartbeat();
    } catch (e) {
      serverStarted = false;
      _connectionController.add(
        'error:Could not start server on $ip:${SocketConstants.defaultPort} - $e',
      );
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (_activeClients.isNotEmpty) {
        send(SocketConstants.heartbeatMessage);
      }
    });
  }

  void handleConnection(Socket client) {
    _activeClients.add(client);
    // Write errors are reported via `done`; ignore them here, the socket is
    // removed in onDone/onError below.
    client.done.catchError((_) => client);
    _connectionController.add('connected:${client.remoteAddress.address}');

    if (_lastSentMessage != null) {
      _write(client, _lastSentMessage!);
    }

    client.listen(
      (event) {},
      onDone: () {
        _activeClients.remove(client);
        if (!_connectionController.isClosed) {
          final address = _clientAddress(client);
          _connectionController.add('disconnected:$address');
        }
      },
      onError: (error) {
        _activeClients.remove(client);
        if (!_connectionController.isClosed) {
          final address = _clientAddress(client);
          _connectionController.add('disconnected:$address');
        }
      },
    );
  }

  String _clientAddress(Socket client) {
    try {
      return client.remoteAddress.address;
    } catch (_) {
      return 'unknown';
    }
  }

  void send(String message) {
    if (message != SocketConstants.heartbeatMessage) {
      _lastSentMessage = message;
    }
    for (final client in List<Socket>.of(_activeClients)) {
      _write(client, message);
    }
  }

  void _write(Socket client, String message) {
    try {
      client.writeln(Encoder.encodeString(message));
    } catch (_) {
      // The socket is already closed - it will be removed in onDone/onError.
      _activeClients.remove(client);
    }
  }

  Future<void> stop() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _lastSentMessage = null;
    await _server?.close();
    _server = null;

    await Future.wait(
      _activeClients.map((client) => client.close().catchError((_) => client)),
    );

    _activeClients.clear();
    serverStarted = false;
  }

  Future<void> dispose() async {
    await stop();
    await _connectionController.close();
  }
}
