import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

mixin SongAddValidator {
  String? validateAuthor(String? value, AppLocalizations localizations) {
    if (value == null || value.isEmpty) {
      return localizations.authorIsRequired;
    }

    return null;
  }

  String? validateTitle(
    String? value,
    AppLocalizations localizations, {
    required bool Function(String title) isTitleTaken,
  }) {
    if (value == null || value.isEmpty) {
      return localizations.titleIsRequired;
    }

    if (isTitleTaken(value)) {
      return localizations.thereIsAlreadySongWithThisTitle;
    }

    return null;
  }

  String? validateText(String? value, AppLocalizations localizations) {
    if (value == null || value.isEmpty) {
      return localizations.textIsRequired;
    }

    return null;
  }
}
