import 'package:material_ui/material_ui.dart';

/// Shown instead of an edit form when the edited item does not exist (e.g.
/// it was deleted) - an empty form could be saved as a new, broken item.
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
