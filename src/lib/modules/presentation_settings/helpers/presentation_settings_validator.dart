import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';

mixin PresentationSettingsValidator {
  String? validateFontSize(String? value, AppLocalizations localizations) {
    final size = int.tryParse(value ?? '');
    if (size == null ||
        size < PrefsKeys.minFontSize ||
        size > PrefsKeys.maxFontSize) {
      return localizations.fontSizeOutOfRange(
        PrefsKeys.minFontSize,
        PrefsKeys.maxFontSize,
      );
    }
    return null;
  }
}
