import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/injection_container.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'client_state.dart';

class ClientCubit extends Cubit<ClientState> {
  ClientCubit({Client? client, SharedPreferences? prefs})
    : _client = client ?? sl<Client>(),
      _prefs = prefs ?? sl<SharedPreferences>(),
      super(const ClientConnectionState()) {
    final lastIp = _prefs.getString(PrefsKeys.lastServerIp);
    if (lastIp != null && lastIp.isNotEmpty) {
      emit(state.copyWith(ip: lastIp));
    }

    _disconnectSubscription = _client.disconnectStream.listen((_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          connectionStarted: false,
          isConnected: false,
          connectionError: true,
        ),
      );
    });
  }

  final Client _client;
  final SharedPreferences _prefs;
  StreamSubscription<void>? _disconnectSubscription;

  Stream<dynamic> get dataStream => _client.dataStream;

  void setIp(String ip) {
    emit(state.copyWith(ip: ip.trim(), connectionError: false));
  }

  Future<void> startConnection() async {
    if (_client.isConnected || state.connectionStarted) return;
    if (state.ip.isEmpty) {
      emit(state.copyWith(connectionError: true));
      return;
    }

    emit(state.copyWith(connectionStarted: true, connectionError: false));
    try {
      await _client.connect(state.ip);
      await _prefs.setString(PrefsKeys.lastServerIp, state.ip);
    } catch (_) {
      // The error is reflected by [Client.connectionError].
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        connectionStarted: false,
        isConnected: _client.isConnected,
        connectionError: _client.connectionError,
      ),
    );
  }

  Future<void> stop() async {
    if (_client.isConnected) {
      await _client.stop();
    }
    if (isClosed) return;
    emit(const ClientConnectionState().copyWith(ip: state.ip));
  }

  @override
  Future<void> close() async {
    await _disconnectSubscription?.cancel();
    return super.close();
  }
}
