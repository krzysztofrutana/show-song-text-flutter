import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';

/// Keeps the app in the foreground on Android while a take is recorded, with
/// a "recording" notification. Without it Android gives a background app
/// silence from the microphone - the take would go quiet when the screen is
/// turned off or another app is opened.
///
/// Backed by `RecordingForegroundService` in the Android app. Elsewhere it
/// does nothing.
class RecordingForegroundService {
  const RecordingForegroundService();

  static const _channel = MethodChannel('pomocnik_wokalisty/recording_service');

  Future<void> start() => _call('start');

  Future<void> stop() => _call('stop');

  Future<void> _call(String method) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>(method);
    } catch (error, stackTrace) {
      // Recording still works while the app stays visible.
      ErrorReporting.report(error, stackTrace);
    }
  }
}
