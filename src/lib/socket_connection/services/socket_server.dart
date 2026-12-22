import 'dart:async';
import 'dart:io';

import 'package:encoder/encoder.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_constants.dart';

/// Why the server is not running although it was started.
enum ServerError {
  /// The device has no Wi-Fi or hotspot address. The server starts by itself
  /// as soon as the network is back.
  noNetwork,

  /// The address or port could not be bound.
  bindFailed,
}

class Server {
  Server({
    Duration? heartbeatInterval,
    this._clientTimeout = SocketConstants.serverClientTimeout,
    Future<String?> Function()? localIpResolver,
  }) : _heartbeatInterval =
           heartbeatInterval ?? SocketConstants.heartbeatInterval,
       _resolveLocalIp = localIpResolver ?? _defaultLocalIp;

  ServerSocket? _server;
  Timer? _heartbeatTimer;
  final Duration _heartbeatInterval;
  final Duration _clientTimeout;

  /// Time since the last answer of each client that answers heartbeats -
  /// older app versions do not, so they are never dropped for silence.
  final Map<Socket, Stopwatch> _sinceAnswer = {};
  final Future<String?> Function() _resolveLocalIp;
  String? ip;
  String? _lastSentMessage;
  final List<Socket> _activeClients = [];
  List<Socket> get activeClients => List.unmodifiable(_activeClients);
  bool serverStarted = false;

  /// Set by [start] and cleared by [stop] - the user wants the server to run.
  /// While set, a lost network only pauses the server.
  bool _wantRunning = false;
  bool get wantRunning => _wantRunning;

  /// Why the wanted server is not running, `null` when it runs or is stopped.
  ServerError? error;

  final _connectionController = StreamController<String>.broadcast();
  Stream<String> get connectionStream => _connectionController.stream;

  String? _boundIp;

  /// The last queued [init] / [start] / [stop]. They run one after another:
  /// network changes come in bursts, and overlapping runs could bind the
  /// port twice - one socket would keep it while the server reports failure.
  Future<void> _lastOperation = Future.value();

  Future<void> _serially(Future<void> Function() operation) {
    final result = _lastOperation.then((_) => operation());
    _lastOperation = result.catchError((_) {});
    return result;
  }

  /// Refreshes the local IP. While the server is wanted, it follows the
  /// network: it moves to a new address, pauses when the network is lost and
  /// starts again when it is back - so the QR code always shows an address
  /// somebody listens on.
  Future<void> init() => _serially(_init);

  Future<void> _init() async {
    final newIp = await _resolveLocalIp();
    if (!_wantRunning) {
      ip = newIp;
      return;
    }
    if (serverStarted && newIp == _boundIp) return;

    // Keep the current text, so reconnecting clients get it right away.
    final lastMessage = _lastSentMessage;
    await _close();
    ip = newIp;
    await _bind();
    _lastSentMessage = lastMessage;
  }

  Future<void> start() => _serially(_start);

  Future<void> _start() async {
    _wantRunning = true;
    if (serverStarted) return;
    ip ??= await _resolveLocalIp();
    await _bind();
  }

  Future<void> _bind() async {
    final address = ip;
    if (address == null) {
      error = ServerError.noNetwork;
      _notify('error:noNetwork');
      return;
    }

    // Never leave a previous socket holding the port.
    if (_server != null) await _close();

    try {
      final server = await ServerSocket.bind(
        address,
        SocketConstants.defaultPort,
      );
      _server = server;
      server.listen(handleConnection);

      _boundIp = address;
      serverStarted = true;
      error = null;
      _startHeartbeat();
      _notify('started');
    } catch (e) {
      serverStarted = false;
      error = ServerError.bindFailed;
      _notify(
        'error:Could not start server on $address:'
        '${SocketConstants.defaultPort} - $e',
      );
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      _dropSilentClients();
      if (_activeClients.isNotEmpty) {
        send(SocketConstants.heartbeatMessage);
      }
    });
  }

  /// A phone that lost its Wi-Fi does not say goodbye - without this it
  /// would be counted as connected for many minutes.
  void _dropSilentClients() {
    final silent = [
      for (final MapEntry(key: client, value: sinceAnswer)
          in _sinceAnswer.entries)
        if (sinceAnswer.elapsed > _clientTimeout) client,
    ];
    for (final client in silent) {
      _removeClient(client);
      client.destroy();
    }
  }

  void _removeClient(Socket client) {
    _sinceAnswer.remove(client);
    if (!_activeClients.remove(client)) return;
    _notify('disconnected:${_clientAddress(client)}');
  }

  void handleConnection(Socket client) {
    _activeClients.add(client);
    // Write errors are reported via `done`; ignore them here, the socket is
    // removed in onDone/onError below.
    client.done.catchError((_) => client);
    _notify('connected:${client.remoteAddress.address}');

    // Tells a reconnecting client right away that the server really is back.
    _write(client, SocketConstants.heartbeatMessage);
    if (_lastSentMessage != null) {
      _write(client, _lastSentMessage!);
    }

    client.listen(
      (_) => _sinceAnswer[client] = Stopwatch()..start(),
      onDone: () => _removeClient(client),
      onError: (_) => _removeClient(client),
    );
  }

  void _notify(String event) {
    if (!_connectionController.isClosed) _connectionController.add(event);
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
      // The socket is already closed.
      _removeClient(client);
    }
  }

  /// Stops the server - it stays down until [start] is called again.
  Future<void> stop() => _serially(() async {
    _wantRunning = false;
    error = null;
    await _close();
  });

  Future<void> _close() async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _lastSentMessage = null;
    await _server?.close();
    _server = null;
    _boundIp = null;

    await Future.wait(
      _activeClients.map((client) => client.close().catchError((_) => client)),
    );

    _activeClients.clear();
    _sinceAnswer.clear();
    serverStarted = false;
  }

  Future<void> dispose() async {
    await stop();
    await _connectionController.close();
  }

  /// The Wi-Fi address, or - when the device shares its own hotspot and has
  /// no Wi-Fi address - the address of its hotspot / LAN interface.
  static Future<String?> _defaultLocalIp() async {
    try {
      final wifiIp = await NetworkInfo().getWifiIP();
      if (wifiIp != null && wifiIp.isNotEmpty) return wifiIp;
    } catch (_) {
      // Fall back to the interfaces below.
    }

    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      return pickLanAddress({
        for (final interface in interfaces)
          interface.name: [for (final a in interface.addresses) a.address],
      });
    } catch (_) {
      return null;
    }
  }

  static final _lanInterface = RegExp(r'^(wlan|swlan|ap|softap|eth)');
  static final _mobileInterface = RegExp(
    r'^(rmnet|v4-rmnet|ccmni|pdp|radio|clat|tun|dummy|lo)',
  );

  /// Picks the LAN address from the device's interfaces (name -> IPv4
  /// addresses): Wi-Fi / hotspot / Ethernet interfaces first, then any other
  /// private address that is not on a mobile data interface - carriers use
  /// private ranges too.
  static String? pickLanAddress(Map<String, List<String>> interfaces) {
    String? firstPrivate(bool Function(String name) accept) {
      for (final MapEntry(key: name, value: addresses) in interfaces.entries) {
        if (!accept(name)) continue;
        for (final address in addresses) {
          if (isPrivateLanAddress(address)) return address;
        }
      }
      return null;
    }

    return firstPrivate(_lanInterface.hasMatch) ??
        firstPrivate((name) => !_mobileInterface.hasMatch(name));
  }

  /// Whether [ip] is a private IPv4 address (10/8, 172.16/12, 192.168/16) -
  /// the ranges used by Wi-Fi networks and hotspots, never by mobile data.
  static bool isPrivateLanAddress(String ip) {
    final parts = ip.split('.').map(int.tryParse).toList();
    if (parts.length != 4 || parts.any((p) => p == null)) return false;
    final a = parts[0]!;
    final b = parts[1]!;
    return a == 10 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168);
  }
}
