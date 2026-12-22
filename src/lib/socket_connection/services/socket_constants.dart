class SocketConstants {
  static const int defaultPort = 55555;
  static const Duration connectTimeout = Duration(seconds: 5);

  /// Up to version 0.9.5 the server sent it every 30 s.
  static const Duration heartbeatInterval = Duration(seconds: 5);

  /// How long a client waits for any data from a server that sends
  /// heartbeats every 30 s, or whose pace is not known yet.
  static const Duration clientWatchdogTimeout = Duration(seconds: 90);

  /// The same for a server known to send a heartbeat every
  /// [heartbeatInterval] - an audience must not look at a frozen text long.
  static const Duration clientFastWatchdogTimeout = Duration(seconds: 16);

  /// The server drops a client that answered heartbeats and stopped.
  static const Duration serverClientTimeout = Duration(seconds: 16);

  /// How long a reconnecting client waits for the first data. Older servers
  /// may stay silent - a connection that survives this long counts too.
  static const Duration firstDataTimeout = Duration(seconds: 2);
  static const String heartbeatMessage = '__ping__';
}
