import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// A message with a spinner, shown while [future] runs. It closes itself
/// when the future completes and cannot be dismissed with Back.
class ProgressDialog extends StatefulWidget {
  const ProgressDialog({
    super.key,
    required this.future,
    required this.message,
  });

  final Future<void> future;
  final String message;

  @override
  State<ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<ProgressDialog> {
  @override
  void initState() {
    super.initState();
    unawaited(_closeWhenDone());
  }

  /// An error is not caught - it reaches the app's error reporting.
  Future<void> _closeWhenDone() async {
    try {
      await widget.future;
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(widget.message)),
          ],
        ),
      ),
    );
  }
}
