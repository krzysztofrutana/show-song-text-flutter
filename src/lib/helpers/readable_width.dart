import 'package:flutter/widgets.dart';

/// Keeps lists and forms at a readable width on wide windows (tablets,
/// landscape, desktop) by centering them, instead of stretching them over
/// the whole screen. On phones it changes nothing.
///
/// Not meant for the presentation screens - there the text should use the
/// whole display.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
