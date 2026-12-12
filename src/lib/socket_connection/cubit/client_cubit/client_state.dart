part of 'client_cubit.dart';

class ClientState extends Equatable {
  const ClientState({
    required this.ip,
    required this.connectionStarted,
    required this.isConnected,
    required this.connectionError,
    this.reconnecting = false,
  });

  final String ip;
  final bool connectionStarted;
  final bool isConnected;
  final bool connectionError;

  /// The connection was lost and the cubit tries to get it back - the screen
  /// keeps showing the last text meanwhile.
  final bool reconnecting;

  ClientState copyWith({
    String? ip,
    bool? connectionStarted,
    bool? isConnected,
    bool? connectionError,
    bool? reconnecting,
  }) {
    return ClientState(
      ip: ip ?? this.ip,
      connectionStarted: connectionStarted ?? this.connectionStarted,
      isConnected: isConnected ?? this.isConnected,
      connectionError: connectionError ?? this.connectionError,
      reconnecting: reconnecting ?? this.reconnecting,
    );
  }

  @override
  List<Object?> get props => [
    ip,
    connectionStarted,
    isConnected,
    connectionError,
    reconnecting,
  ];
}

final class ClientConnectionState extends ClientState {
  const ClientConnectionState()
    : super(
        ip: '',
        connectionStarted: false,
        isConnected: false,
        connectionError: false,
      );
}
