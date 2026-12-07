import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

mixin PlaylistEditValidator {
  String? validateName(
    String? value,
    AppLocalizations localizations, {
    required bool Function(String name) isNameTaken,
  }) {
    if (value == null || value.isEmpty) {
      return localizations.nameIsRequired;
    }

    if (isNameTaken(value)) {
      return localizations.thereIsAlreadyPlaylistWithThisName;
    }

    return null;
  }
}
