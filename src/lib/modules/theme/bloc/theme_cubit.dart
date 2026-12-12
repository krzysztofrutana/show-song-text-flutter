import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme_state.dart';

class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({required SharedPreferences prefs})
    : _prefs = prefs,
      super(ThemeInitial(_getThemeMode(prefs)));

  final SharedPreferences _prefs;

  static ThemeMode _getThemeMode(SharedPreferences prefs) {
    final themeName = prefs.getString(PrefsKeys.themeMode);
    if (themeName == null) return ThemeMode.system;
    return ThemeMode.values.firstWhere(
      (e) => e.name == themeName,
      orElse: () => ThemeMode.system,
    );
  }

  void setThemeMode(ThemeMode themeMode) {
    _prefs.setString(PrefsKeys.themeMode, themeMode.name);
    emit(ThemeChanged(themeMode));
  }
}
