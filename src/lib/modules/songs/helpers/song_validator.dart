import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

/// Validation of the song form, shared by adding and editing a song.
mixin SongValidator {
  String? validateAuthor(String? value, AppLocalizations localizations) {
    if (value == null || value.trim().isEmpty) {
      return localizations.authorIsRequired;
    }
    return null;
  }

  /// Song titles must be unique - [isTitleTaken] tells whether another song
  /// already uses the title.
  String? validateTitle(
    String? value,
    AppLocalizations localizations, {
    required bool Function(String title) isTitleTaken,
  }) {
    if (value == null || value.trim().isEmpty) {
      return localizations.titleIsRequired;
    }
    if (isTitleTaken(value)) {
      return localizations.thereIsAlreadySongWithThisTitle;
    }
    return null;
  }

  String? validateText(String? value, AppLocalizations localizations) {
    if (value == null || value.trim().isEmpty) {
      return localizations.textIsRequired;
    }
    return null;
  }
}
