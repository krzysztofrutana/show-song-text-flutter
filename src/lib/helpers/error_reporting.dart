import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Sends an error to wherever errors are collected.
typedef ErrorReporter =
    void Function(Object error, StackTrace? stackTrace, {required bool fatal});

/// Single entry point for unexpected errors.
///
/// [install] routes framework errors, uncaught async errors and bloc errors
/// to [report]. By default they are only logged; to collect them from users'
/// devices pass a reporter that forwards to a crash reporting service, e.g.
/// `FirebaseCrashlytics.instance.recordError` (remember to mention it in the
/// privacy policy).
abstract final class ErrorReporting {
  static ErrorReporter _reporter = _log;

  /// Installs the global handlers. Call once, before `runApp`.
  static void install({ErrorReporter? reporter}) {
    _reporter = reporter ?? _log;

    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      report(details.exception, details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stackTrace) {
      report(error, stackTrace, fatal: true);
      return true;
    };

    Bloc.observer = const _ReportingBlocObserver();
  }

  /// Reports an error that was handled (the user saw a friendly message)
  /// but should still be looked into.
  static void report(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
  }) {
    _reporter(error, stackTrace, fatal: fatal);
  }

  static void _log(
    Object error,
    StackTrace? stackTrace, {
    required bool fatal,
  }) {
    final label = fatal ? 'Uncaught error' : 'Error';
    if (kReleaseMode) {
      // `developer.log` reaches only a debugger - in a release build
      // `debugPrint` is what lands in logcat (`adb logcat -s flutter`).
      debugPrint('pomocnik_wokalisty: $label: $error\n${stackTrace ?? ''}');
      return;
    }
    developer.log(
      label,
      name: 'pomocnik_wokalisty',
      error: error,
      stackTrace: stackTrace,
      level: fatal ? 1200 : 1000,
    );
  }
}

class _ReportingBlocObserver extends BlocObserver {
  const _ReportingBlocObserver();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    ErrorReporting.report(error, stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
