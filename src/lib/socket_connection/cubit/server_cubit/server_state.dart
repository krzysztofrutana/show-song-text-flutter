part of 'server_cubit.dart';

class ServerState extends Equatable {
  const ServerState({
    this.serverStarted = false,
    this.activeClientsCount = 0,
    this.ip,
    this.error,
  });

  final bool serverStarted;
  final int activeClientsCount;
  final String? ip;

  /// Why the started server is not running (see [ServerError]).
  final ServerError? error;

  ServerState copyWith({
    bool? serverStarted,
    int? activeClientsCount,
    String? ip,
  }) {
    return ServerState(
      serverStarted: serverStarted ?? this.serverStarted,
      activeClientsCount: activeClientsCount ?? this.activeClientsCount,
      ip: ip ?? this.ip,
      error: error,
    );
  }

  @override
  List<Object?> get props => [serverStarted, activeClientsCount, ip, error];
}
