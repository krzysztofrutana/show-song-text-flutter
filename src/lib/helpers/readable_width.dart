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
    // Centered horizontally only, and as tall as the screen: under a plain
    // Center a short scroll view (e.g. the settings) shrank to its content
    // and sat in the middle of the screen.
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(height: double.infinity, child: child),
      ),
    );
  }
}
