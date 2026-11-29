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

  test('reports a lost connection', () async {
    final cubit = ClientCubit(client: client, prefs: prefs)..setIp(localhost);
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
}
