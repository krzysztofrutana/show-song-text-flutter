import 'dart:async';

import 'package:hive_ce/hive_ce.dart';

extension BoxWatchQuery<E> on Box<E> {
  /// Emits the result of [query] as soon as the stream is listened to and
  /// again after every change in the box.
  ///
  /// Lets the UI follow the stored data instead of reloading it by hand
  /// after each write.
  Stream<T> watchQuery<T>(T Function() query) {
    late final StreamController<T> controller;
    StreamSubscription<BoxEvent>? subscription;

    controller = StreamController<T>(
      onListen: () {
        subscription = watch().listen(
          (_) => controller.add(query()),
          onError: controller.addError,
        );
        controller.add(query());
      },
      onCancel: () => subscription?.cancel(),
    );

    return controller.stream;
  }
}
