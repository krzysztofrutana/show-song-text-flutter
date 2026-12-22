import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Page turner pedals - Bluetooth keyboards that send Page Up / Down, arrows
/// or space, depending on the model and its mode.
abstract final class PageTurner {
  static final forwardKeys = {
    LogicalKeyboardKey.pageDown,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.space,
  };
  static final backKeys = {
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.arrowUp,
  };

  /// One press scrolls by most of the screen, so the last lines stay visible
  /// as a point of reference.
  static const _scrollFraction = 0.8;

  /// Shortest time between two moves - a held pedal repeats its key.
  static const throttle = Duration(milliseconds: 200);

  /// Scrolls the text by one press. Returns `false` when it is already at its
  /// end (or beginning).
  static bool scroll(ScrollController? controller, {required bool forward}) {
    if (controller == null || !controller.hasClients) return false;

    final position = controller.position;
    final atEdge = forward
        ? position.pixels >= position.maxScrollExtent - 1
        : position.pixels <= position.minScrollExtent + 1;
    if (atEdge) return false;

    final step = position.viewportDimension * _scrollFraction;
    controller.animateTo(
      (position.pixels + (forward ? step : -step)).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    return true;
  }
}
