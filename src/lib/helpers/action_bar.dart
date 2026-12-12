import 'package:material_ui/material_ui.dart';

/// A flat button with an icon above its label - the action rows of the
/// forms and lists. Put several in a row with `Expanded`.
class ActionBarButton extends StatelessWidget {
  const ActionBarButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.destructive = false,
  });

  final VoidCallback? onPressed;
  final Widget icon;
  final String label;

  /// Shown in the error color (delete, cancel).
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: theme.scaffoldBackgroundColor,
        foregroundColor: destructive
            ? theme.colorScheme.error
            : theme.colorScheme.onSurface,
        elevation: 0,
        shape: const RoundedRectangleBorder(),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
