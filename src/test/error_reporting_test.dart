import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';

class _FailingCubit extends Cubit<int> {
  _FailingCubit() : super(0);

  void fail() => addError(StateError('broken'), StackTrace.current);
}

void main() {
  late List<(Object, bool)> reported;
  late FlutterExceptionHandler? previousFlutterHandler;
  late BlocObserver previousObserver;

  setUp(() {
    reported = [];
    previousFlutterHandler = FlutterError.onError;
    previousObserver = Bloc.observer;
    ErrorReporting.install(
      reporter: (error, stackTrace, {required fatal}) =>
          reported.add((error, fatal)),
    );
  });

  tearDown(() {
    FlutterError.onError = previousFlutterHandler;
    Bloc.observer = previousObserver;
  });

  test('report forwards handled errors as non-fatal', () {
    ErrorReporting.report(Exception('download failed'), StackTrace.current);

    expect(reported.single.$2, isFalse);
  });

  test('bloc errors reach the reporter', () async {
    final cubit = _FailingCubit();
    cubit.fail();
    await cubit.close();

    expect(reported.single.$1, isA<StateError>());
  });
}
