import 'dart:async';
import 'dart:io';

import 'package:encoder/encoder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_client.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_constants.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_server.dart';

void main() {
  group('SocketConnection Integration', () {
    late Server server;
    late Client client;
    const localhost = '127.0.0.1';

    setUp(() {
      server = Server();
      client = Client();
      server.ip = localhost;
    });

    tearDown(() async {
      await server.stop();
      await client.stop();
      await server.dispose();
      client.dispose();
    });

    test('Server starts and stops correctly', () async {
      await server.start();
      expect(server.serverStarted, isTrue);

      await server.stop();
      expect(server.serverStarted, isFalse);
    });

    test('Client connects to server and receives data', () async {
      await server.start();
      expect(server.serverStarted, isTrue);

      final completer = Completer<String>();
      client.dataStream.listen((data) {
        if (!completer.isCompleted) {
          completer.complete(Encoder.decodeString(data));
        }
      });

      await client.connect(localhost);
      expect(client.isConnected, isTrue);

      const testMessage = '{"test": "message"}';
      server.send(testMessage);

      final receivedMessage = await completer.future.timeout(
        const Duration(seconds: 2),
      );
      expect(receivedMessage, contains(testMessage));
    });

    test('Server handles multiple clients', () async {
      await server.start();

      final client1 = Client();
      final client2 = Client();

      await client1.connect(localhost);
      await client2.connect(localhost);

      expect(server.activeClients.length, 2);

      await client1.stop();
      // Small delay to allow server to detect disconnection
      await Future.delayed(const Duration(milliseconds: 100));
      expect(server.activeClients.length, 1);

      await client2.stop();
      await Future.delayed(const Duration(milliseconds: 100));
      expect(server.activeClients.length, 0);

      client1.dispose();
      client2.dispose();
    });

    test('LineSplitter handles multiple messages correctly', () async {
      await server.start();
      await client.connect(localhost);

      final receivedMessages = <String>[];
      client.dataStream.listen((data) {
        receivedMessages.add(Encoder.decodeString(data));
      });

      server.send('message1');
      server.send('message2');

      await Future.delayed(const Duration(milliseconds: 200));
      expect(receivedMessages.length, 2);
      expect(receivedMessages[0], contains('message1'));
      expect(receivedMessages[1], contains('message2'));
    });

    test('Heartbeat is filtered and not passed to data stream', () async {
      await server.start();
      await client.connect(localhost);

      final receivedMessages = <String>[];
      client.dataStream.listen((data) {
        receivedMessages.add(Encoder.decodeString(data));
      });

      server.send(SocketConstants.heartbeatMessage);
      server.send('real_data');

      await Future.delayed(const Duration(milliseconds: 200));
      expect(receivedMessages.length, 1);
      expect(receivedMessages[0], contains('real_data'));
    });

    test('New client receives last sent message on connect', () async {
      await server.start();

      final client1 = Client();
      await client1.connect(localhost);

      const testMessage = '{"page": "test"}';
      server.send(testMessage);

      final client2 = Client();
      final receivedMessages = <String>[];
      client2.dataStream.listen((data) {
        receivedMessages.add(Encoder.decodeString(data));
      });
      await client2.connect(localhost);

      await Future.delayed(const Duration(milliseconds: 200));
      expect(receivedMessages.length, 1);
      expect(receivedMessages[0], contains(testMessage));

      await client1.stop();
      await client2.stop();
      client1.dispose();
      client2.dispose();
    });

    test('New client receives the most recent message only', () async {
      await server.start();

      final client1 = Client();
      await client1.connect(localhost);

      server.send('first_message');
      server.send('second_message');

      final client2 = Client();
      final receivedMessages = <String>[];
      client2.dataStream.listen((data) {
        receivedMessages.add(Encoder.decodeString(data));
      });
      await client2.connect(localhost);

      await Future.delayed(const Duration(milliseconds: 200));
      expect(receivedMessages.length, 1);
      expect(receivedMessages[0], contains('second_message'));
      expect(receivedMessages[0], isNot(contains('first_message')));

      await client1.stop();
      await client2.stop();
      client1.dispose();
      client2.dispose();
    });

    test('Heartbeat does not overwrite last sent message', () async {
      await server.start();

      final client1 = Client();
      await client1.connect(localhost);

      server.send('important_data');
      server.send(SocketConstants.heartbeatMessage);

      final client2 = Client();
      final receivedMessages = <String>[];
      client2.dataStream.listen((data) {
        receivedMessages.add(Encoder.decodeString(data));
      });
      await client2.connect(localhost);

      await Future.delayed(const Duration(milliseconds: 200));
      expect(receivedMessages.length, 1);
      expect(receivedMessages[0], contains('important_data'));

      await client1.stop();
      await client2.stop();
      client1.dispose();
      client2.dispose();
    });

    test('Last message is cleared when server stops', () async {
      await server.start();
      await client.connect(localhost);

      server.send('data_before_stop');
      await Future.delayed(const Duration(milliseconds: 50));

      await server.stop();

      final newServer = Server();
      newServer.ip = localhost;
      await newServer.start();

      final newClient = Client();
      final receivedMessages = <String>[];
      newClient.dataStream.listen((data) {
        receivedMessages.add(Encoder.decodeString(data));
      });
      await newClient.connect(localhost);
      await Future.delayed(const Duration(milliseconds: 200));

      expect(receivedMessages, isEmpty);

      newServer.send('data_after_restart');
      await Future.delayed(const Duration(milliseconds: 100));
      expect(receivedMessages.length, 1);
      expect(receivedMessages[0], contains('data_after_restart'));

      await newClient.stop();
      newClient.dispose();
      await newServer.stop();
      await newServer.dispose();

      server = Server();
      server.ip = localhost;
    });

    test('Watchdog detects no data within timeout', () async {
      final watchdogServer = Server(heartbeatInterval: const Duration(days: 1));
      watchdogServer.ip = localhost;
      await watchdogServer.start();

      final watchdogClient = Client(
        watchdogTimeout: const Duration(milliseconds: 100),
      );
      final errors = <Object>[];
      watchdogClient.dataStream.listen((_) {}, onError: errors.add);
      await watchdogClient.connect(localhost);
      expect(watchdogClient.isConnected, isTrue);

      await Future.delayed(const Duration(milliseconds: 300));

      expect(watchdogClient.isConnected, isFalse);
      expect(watchdogClient.connectionError, isTrue);
      expect(errors.single, isA<ConnectionTimeoutException>());

      await watchdogClient.stop();
      watchdogClient.dispose();
      await watchdogServer.stop();
      await watchdogServer.dispose();
    });

    test('Watchdog is reset by incoming data', () async {
      final watchdogServer = Server(heartbeatInterval: const Duration(days: 1));
      watchdogServer.ip = localhost;
      await watchdogServer.start();

      final watchdogClient = Client(
        watchdogTimeout: const Duration(milliseconds: 300),
      );
      await watchdogClient.connect(localhost);
      expect(watchdogClient.isConnected, isTrue);

      for (var i = 0; i < 5; i++) {
        await Future.delayed(const Duration(milliseconds: 50));
        watchdogServer.send('keep_alive_$i');
      }

      expect(watchdogClient.isConnected, isTrue);

      await Future.delayed(const Duration(milliseconds: 100));
      expect(watchdogClient.isConnected, isTrue);

      await watchdogClient.stop();
      watchdogClient.dispose();
      await watchdogServer.stop();
      await watchdogServer.dispose();
    });

    test('Watchdog is reset by heartbeat', () async {
      final heartbeatServer = Server(
        heartbeatInterval: const Duration(milliseconds: 30),
      );
      heartbeatServer.ip = localhost;
      await heartbeatServer.start();

      final watchdogClient = Client(
        watchdogTimeout: const Duration(milliseconds: 100),
      );
      await watchdogClient.connect(localhost);
      expect(watchdogClient.isConnected, isTrue);

      await Future.delayed(const Duration(milliseconds: 400));

      expect(watchdogClient.isConnected, isTrue);

      await watchdogClient.stop();
      watchdogClient.dispose();
      await heartbeatServer.stop();
      await heartbeatServer.dispose();
    });
  });

  group('A connection that dies without a goodbye', () {
    test('a client that stopped answering is dropped', () async {
      final server = Server(
        heartbeatInterval: const Duration(milliseconds: 20),
        clientTimeout: const Duration(milliseconds: 700),
      )..ip = '127.0.0.1';
      addTearDown(server.dispose);
      await server.start();

      // Answers once, then keeps the connection open in silence.
      final frozen = await Socket.connect('127.0.0.1', 55555);
      addTearDown(frozen.destroy);
      frozen.listen((_) {});
      frozen.writeln('answer');
      // An older app version - never answers.
      final old = await Socket.connect('127.0.0.1', 55555);
      addTearDown(old.destroy);
      old.listen((_) {});
      final client = Client();
      addTearDown(client.dispose);
      await client.connect('127.0.0.1');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(server.activeClients, hasLength(3));

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(server.activeClients, hasLength(2));
      expect(client.isConnected, isTrue);
      await client.stop();
    });

    test('silence of a server with a fast heartbeat is noticed soon', () async {
      final server = await ServerSocket.bind('127.0.0.1', 0);
      addTearDown(server.close);
      final accepted = <Socket>[];
      server.listen((socket) {
        accepted.add(socket);
        socket.listen((_) {});
      });
      final client = Client(
        port: server.port,
        fastWatchdogTimeout: const Duration(milliseconds: 200),
      );
      addTearDown(client.dispose);
      await client.connect('127.0.0.1');
      // One heartbeat does not tell the pace - the long limit applies.
      final ping = Encoder.encodeString(SocketConstants.heartbeatMessage);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      accepted.single.writeln(ping);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      accepted.single.writeln(ping);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(client.isConnected, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(client.isConnected, isFalse);

      // The next connection to the same server never says a word.
      await client.connect('127.0.0.1');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(client.isConnected, isFalse);
      for (final socket in accepted) {
        socket.destroy();
      }
    });
  });

  group('Server follows the network', () {
    String? localIp;
    late Server server;

    setUp(() {
      localIp = '127.0.0.1';
      server = Server(localIpResolver: () async => localIp);
    });

    tearDown(() => server.dispose());

    test(
      'pauses when the network is lost and restarts when it is back',
      () async {
        await server.start();
        expect(server.serverStarted, isTrue);

        localIp = null;
        await server.init();
        expect(server.serverStarted, isFalse);
        expect(server.wantRunning, isTrue);
        expect(server.error, ServerError.noNetwork);

        localIp = '127.0.0.1';
        await server.init();
        expect(server.serverStarted, isTrue);
        expect(server.error, isNull);
      },
    );

    test('a text sent without a network reaches clients afterwards', () async {
      await server.start();
      server.send('first song');
      localIp = null;
      await server.init();
      server.send('second song');
      localIp = '127.0.0.1';
      await server.init();

      final client = Client();
      addTearDown(client.dispose);
      final received = client.dataStream.first;
      await client.connect('127.0.0.1');
      expect(
        Encoder.decodeString(
          await received.timeout(const Duration(seconds: 2)),
        ),
        'second song',
      );
      await client.stop();
    });

    test('started without a network, runs once the network appears', () async {
      localIp = null;
      await server.start();
      expect(server.serverStarted, isFalse);
      expect(server.error, ServerError.noNetwork);

      localIp = '127.0.0.1';
      await server.init();
      expect(server.serverStarted, isTrue);
    });

    test('moves to a new address', () async {
      await server.start();

      localIp = '127.0.0.2';
      await server.init();
      expect(server.serverStarted, isTrue);
      expect(server.ip, '127.0.0.2');
    });

    test('overlapping network changes leave one running server', () async {
      await server.start();

      localIp = '127.0.0.2';
      // Connectivity events arrive in bursts.
      await Future.wait([server.init(), server.init(), server.init()]);

      expect(server.serverStarted, isTrue);
      expect(server.error, isNull);
      expect(server.ip, '127.0.0.2');
      // The previous address is released.
      await expectLater(
        Socket.connect('127.0.0.1', SocketConstants.defaultPort),
        throwsA(isA<SocketException>()),
      );
    });

    test('stays down after stop, even when the network changes', () async {
      await server.start();
      await server.stop();

      await server.init();
      expect(server.serverStarted, isFalse);
      expect(server.wantRunning, isFalse);
      expect(server.error, isNull);
    });

    test('reports an address that cannot be bound', () async {
      localIp = '203.0.113.1'; // TEST-NET-3, not assigned to this machine.
      await server.start();
      expect(server.serverStarted, isFalse);
      expect(server.error, ServerError.bindFailed);
    });
  });

  group('Server.pickLanAddress', () {
    test('prefers Wi-Fi / hotspot interfaces over mobile data', () {
      expect(
        Server.pickLanAddress({
          'rmnet_data0': ['10.12.0.7'],
          'ap0': ['192.168.43.1'],
        }),
        '192.168.43.1',
      );
    });

    test('never picks a mobile data or loopback address', () {
      expect(
        Server.pickLanAddress({
          'rmnet_data0': ['10.12.0.7'],
          'ccmni1': ['10.1.1.1'],
          'lo': ['127.0.0.1'],
        }),
        isNull,
      );
    });

    test('accepts a private address on an unknown interface', () {
      expect(
        Server.pickLanAddress({
          'usb0': ['172.20.10.2'],
          'en0': ['8.8.8.8'],
        }),
        '172.20.10.2',
      );
    });

    test('isPrivateLanAddress', () {
      expect(Server.isPrivateLanAddress('192.168.1.5'), isTrue);
      expect(Server.isPrivateLanAddress('172.31.0.1'), isTrue);
      expect(Server.isPrivateLanAddress('172.32.0.1'), isFalse);
      expect(Server.isPrivateLanAddress('100.64.0.1'), isFalse);
      expect(Server.isPrivateLanAddress('abc'), isFalse);
    });
  });
}
