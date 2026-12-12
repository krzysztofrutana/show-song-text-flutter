import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

/// The rounded search field above the song and playlist lists, with an
/// optional widget next to it (the sort menu).
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.onChanged,
    this.initialValue,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
  });

  final ValueChanged<String> onChanged;

  /// The list may be filtered already when the field is rebuilt - it must
  /// start from that query, not from an invisible one.
  final String? initialValue;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      initialValue: initialValue,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: AppLocalizations.of(context)!.search,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(25)),
        ),
        prefixIcon: const Icon(Icons.search),
      ),
    );
    return Padding(
      padding: padding,
      child: trailing == null
          ? field
          : Row(
              children: [
                Expanded(child: field),
                const SizedBox(width: 8),
                trailing!,
              ],
            ),
    );
  }
}
