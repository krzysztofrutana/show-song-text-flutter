import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while at least one user needs it.
///
/// Several parts of the app keep the screen on at the same time (e.g. a
/// presentation and a recording started in it), so every [enable] must be
/// paired with a [disable] - the screen may turn off only after the last one.
class WakelockHelper {
  WakelockHelper({@visibleForTesting void Function(bool enabled)? setWakelock})
    : _setWakelock = setWakelock ?? _setPlatformWakelock;

  static late final WakelockHelper instance;

  static bool _init = false;
  static bool get isInitialized => _init;

  static void init() {
    if (_init) return;
    instance = WakelockHelper();
    _init = true;
  }

  final void Function(bool enabled) _setWakelock;
  int _users = 0;

  void enable() {
    _users++;
    if (_users == 1) _setWakelock(true);
  }

  void disable() {
    if (_users == 0) return;
    _users--;
    if (_users == 0) _setWakelock(false);
  }

  static void _setPlatformWakelock(bool enabled) {
    enabled ? WakelockPlus.enable() : WakelockPlus.disable();
  }
}
