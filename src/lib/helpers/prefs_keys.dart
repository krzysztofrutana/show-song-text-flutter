/// Keys used in [SharedPreferences]. Keep them in one place so that a typo
/// cannot silently create a new setting.
class PrefsKeys {
  static const String fontSize = 'fontSize';
  static const String language = 'lang';
  static const String themeMode = 'themeMode';
  static const String songsSortOption = 'songsSortOption';
  static const String lastServerIp = 'lastServerIp';

  /// Removed setting (horizontal text mode was withdrawn). Only used to clean
  /// up the stored value.
  static const String legacyTextScrollMode = 'textScrollMode';

  static const int defaultFontSize = 15;

  static const minFontSize = 6;

  static const maxFontSize = 100;
}
