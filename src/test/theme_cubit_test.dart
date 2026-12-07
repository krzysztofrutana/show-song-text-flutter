import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> prefsWith(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferences.getInstance();
  }

  test('follows the system theme by default', () async {
    final cubit = ThemeCubit(prefs: await prefsWith({}));
    expect(cubit.state.themeMode, ThemeMode.system);
    await cubit.close();
  });

  test('restores the saved theme', () async {
    final cubit = ThemeCubit(
      prefs: await prefsWith({PrefsKeys.themeMode: 'dark'}),
    );
    expect(cubit.state.themeMode, ThemeMode.dark);
    await cubit.close();
  });

  test('falls back to the system theme for an unknown value', () async {
    final cubit = ThemeCubit(
      prefs: await prefsWith({PrefsKeys.themeMode: 'sepia'}),
    );
    expect(cubit.state.themeMode, ThemeMode.system);
    await cubit.close();
  });

  test('saves the chosen theme', () async {
    final prefs = await prefsWith({});
    final cubit = ThemeCubit(prefs: prefs)..setThemeMode(ThemeMode.light);

    expect(cubit.state.themeMode, ThemeMode.light);
    expect(prefs.getString(PrefsKeys.themeMode), 'light');
    await cubit.close();
  });
}
