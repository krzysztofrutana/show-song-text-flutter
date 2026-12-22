import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';

class PolicyDialog extends StatefulWidget {
  const PolicyDialog({super.key, this.radius = 8, required this.mdFileName});

  final double radius;
  final String mdFileName;

  @override
  State<PolicyDialog> createState() => _PolicyDialogState();
}

class _PolicyDialogState extends State<PolicyDialog> {
  // Loaded once - rebuilding the dialog must not reload the document.
  late final Future<String> _document = rootBundle.loadString(
    'assets/markdown/${widget.mdFileName}',
  );

  double get radius => widget.radius;

  /// The markdown package reads its colors from Flutter's own Theme, not from
  /// the one of `material_ui` - in the dark theme it drew black text on
  /// a dark dialog.
  MarkdownStyleSheet _styleSheet(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = TextStyle(color: colors.onSurface);
    return MarkdownStyleSheet(
      a: TextStyle(color: colors.primary),
      p: text,
      h1: text,
      h2: text,
      h3: text,
      h4: text,
      h5: text,
      h6: text,
      listBullet: text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Column(
        children: [
          Expanded(
            child: FutureBuilder<String>(
              future: _document,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Markdown(
                    data: snapshot.data!,
                    styleSheet: _styleSheet(context),
                  );
                }

                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
          MaterialButton(
            padding: const EdgeInsets.all(0),
            color: AppColors.of(context).brand,
            onPressed: () => Navigator.of(context).pop(),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(radius),
                bottomRight: Radius.circular(radius),
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(radius),
                  bottomRight: Radius.circular(radius),
                ),
              ),
              alignment: Alignment.center,
              height: 50,
              width: double.infinity,
              child: Text(
                AppLocalizations.of(context)!.ok,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.of(context).onBrand,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
