import 'dart:async';

import 'package:hive_ce/hive_ce.dart';

extension BoxWatchQuery<E> on Box<E> {
  /// Emits the result of [query] as soon as the stream is listened to and
  /// again after changes in the box.
  ///
  /// Lets the UI follow the stored data instead of reloading it by hand
  /// after each write. Hive sends one event per key, so a batch write
  /// (`putAll`, `deleteAll`) would run [query] - e.g. sorting the whole
  /// library - once per item; changes that arrive together are answered
  /// with a single result.
  Stream<T> watchQuery<T>(T Function() query) {
    late final StreamController<T> controller;
    StreamSubscription<BoxEvent>? subscription;
    Timer? pending;

    controller = StreamController<T>(
      onListen: () {
        subscription = watch().listen((_) {
          pending ??= Timer(Duration.zero, () {
            pending = null;
            if (!controller.isClosed) controller.add(query());
          });
        }, onError: controller.addError);
        controller.add(query());
      },
      onCancel: () {
        pending?.cancel();
        return subscription?.cancel();
      },
    );

    return controller.stream;
  }
}
