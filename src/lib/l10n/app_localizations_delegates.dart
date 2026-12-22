import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

/// Localizations of the app and of its Material widgets.
///
/// Use this instead of `AppLocalizations.localizationsDelegates`: the
/// generated list brings the Material and Cupertino translations of
/// `flutter_localizations`, but the widgets come from `material_ui` /
/// `cupertino_ui` and look up their own localization types. English has a
/// built-in default, so only other languages (Polish) failed with "No
/// MaterialLocalizations found".
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
