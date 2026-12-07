import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

/// Validation of a playlist name, shared by adding and editing a playlist.
mixin PlaylistEditValidator {
  String? validateName(
    String? value,
    AppLocalizations localizations, {
    required bool Function(String name) isNameTaken,
  }) {
    if (value == null || value.trim().isEmpty) {
      return localizations.nameIsRequired;
    }

    if (isNameTaken(value)) {
      return localizations.thereIsAlreadyPlaylistWithThisName;
    }

    return null;
  }
}
