import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/client_cubit/client_cubit.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const localhost = '127.0.0.1';

  late ServerSocket server;
  late List<Socket> serverSockets;
  late Client client;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    serverSockets = [];
    // Port 0 = any free port, so this test can run in parallel with others.
    server = await ServerSocket.bind(localhost, 0);
    server.listen(serverSockets.add);
    client = Client(port: server.port);
  });

  tearDown(() async {
    for (final socket in serverSockets) {
      socket.destroy();
    }
    await server.close();
    client.dispose();
  });

  test('loads the last used server IP', () async {
    await prefs.setString(PrefsKeys.lastServerIp, '10.0.0.5');

    final cubit = ClientCubit(client: client, prefs: prefs);

    expect(cubit.state.ip, '10.0.0.5');
    await cubit.close();
  });

  test('stores the IP after a successful connection', () async {
    final cubit = ClientCubit(client: client, prefs: prefs)..setIp(localhost);

    await cubit.startConnection();

    expect(cubit.state.isConnected, isTrue);
    expect(prefs.getString(PrefsKeys.lastServerIp), localhost);
    await cubit.stop();
    await cubit.close();
  });

  test('reports a lost connection it cannot get back', () async {
    final cubit = ClientCubit(
      client: client,
      prefs: prefs,
      reconnectDelays: const [],
    )..setIp(localhost);
    await cubit.startConnection();
    expect(cubit.state.isConnected, isTrue);

    // Server closes the connection unexpectedly.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    for (final socket in serverSockets) {
      await socket.close();
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(cubit.state.isConnected, isFalse);
    expect(cubit.state.connectionError, isTrue);
    await cubit.close();
  });

  test('stop does not report a connection error', () async {
    final cubit = ClientCubit(client: client, prefs: prefs)..setIp(localhost);
    await cubit.startConnection();

    await cubit.stop();
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(cubit.state.isConnected, isFalse);
    expect(cubit.state.connectionError, isFalse);
    expect(cubit.state.ip, localhost);
    await cubit.close();
  });

  test('empty IP is reported as an error without connecting', () async {
    final cubit = ClientCubit(client: client, prefs: prefs);

    await cubit.startConnection();

    expect(cubit.state.isConnected, isFalse);
    expect(cubit.state.connectionError, isTrue);
    await cubit.close();
  });

  test('gets a lost connection back while the server listens', () async {
    final cubit = ClientCubit(
      client: client,
      prefs: prefs,
      reconnectDelays: const [Duration(milliseconds: 20)],
    )..setIp(localhost);
    await cubit.startConnection();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final reconnected = cubit.stream.firstWhere(
      (state) => state.isConnected && !state.reconnecting,
    );

    // The connection drops, the server keeps running.
    for (final socket in List.of(serverSockets)) {
      await socket.close();
    }

    // This server says nothing, so the connection counts after a while.
    await reconnected.timeout(const Duration(seconds: 5));
    expect(cubit.state.connectionError, isFalse);
    await cubit.stop();
    await cubit.close();
  });

  test('reports an error when the server does not come back', () async {
    final cubit = ClientCubit(
      client: client,
      prefs: prefs,
      reconnectDelays: const [Duration(milliseconds: 20)],
    )..setIp(localhost);
    await cubit.startConnection();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await server.close();
    for (final socket in List.of(serverSockets)) {
      await socket.close();
    }
    await cubit.stream
        .firstWhere((state) => state.connectionError)
        .timeout(const Duration(seconds: 2));

    expect(cubit.state.reconnecting, isFalse);
    await cubit.close();
  });

  test('leaving while connecting does not keep a connection open', () async {
    final cubit = ClientCubit(client: client, prefs: prefs)..setIp(localhost);

    final connecting = cubit.startConnection();
    await cubit.stop();
    await connecting;
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(client.isConnected, isFalse);
    expect(cubit.state.isConnected, isFalse);
    await cubit.close();

    // The client is shared - the screen opened again must connect.
    final next = ClientCubit(client: client, prefs: prefs)..setIp(localhost);
    await next.startConnection();
    expect(next.state.isConnected, isTrue);
    await next.stop();
    await next.close();
  });

  test('connecting by hand replaces a running reconnect', () async {
    final cubit = ClientCubit(
      client: client,
      prefs: prefs,
      reconnectDelays: const [Duration(milliseconds: 200)],
    )..setIp(localhost);
    await cubit.startConnection();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    for (final socket in List.of(serverSockets)) {
      await socket.close();
    }
    await cubit.stream.firstWhere((state) => state.reconnecting);

    await cubit.startConnection();
    expect(cubit.state.isConnected, isTrue);
    expect(cubit.state.reconnecting, isFalse);

    // The old attempt must not open another connection.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(serverSockets, hasLength(2));
    expect(cubit.state.isConnected, isTrue);
    await cubit.stop();
    await cubit.close();
  });

  test('attempts closed at once do not look like a connection', () async {
    final cubit = ClientCubit(
      client: client,
      prefs: prefs,
      reconnectDelays: List.filled(3, const Duration(milliseconds: 20)),
    )..setIp(localhost);
    await cubit.startConnection();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final states = <ClientState>[];
    final subscription = cubit.stream.listen(states.add);
    // From now on every connection is accepted and closed.
    final closing = Timer.periodic(const Duration(milliseconds: 5), (_) {
      for (final socket in serverSockets) {
        socket.destroy();
      }
    });
    await cubit.stream
        .firstWhere((state) => state.connectionError)
        .timeout(const Duration(seconds: 3));
    closing.cancel();
    await subscription.cancel();

    expect(states.where((state) => state.isConnected), isEmpty);
    expect(serverSockets, hasLength(4));
    await cubit.close();
  });
}
