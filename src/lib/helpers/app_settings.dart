import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';

/// Opens the app's page in the system settings, where the user can allow a
/// permission that was denied (microphone, camera). Android only.
abstract final class AppSettings {
  static const _channel = MethodChannel('pomocnik_wokalisty/app_settings');

  static Future<void> open() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('open');
    } catch (error, stackTrace) {
      ErrorReporting.report(error, stackTrace);
    }
  }
}
