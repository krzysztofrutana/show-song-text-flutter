import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/modules/localization/bloc/localization_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> prefsWith(Map<String, Object> values) {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferences.getInstance();
  }

  test('uses the saved language', () async {
    final prefs = await prefsWith({PrefsKeys.language: 'pl'});
    final cubit = LocalizationCubit(prefs: prefs, platformLanguageCode: 'en');
    expect(cubit.state.locale, const Locale('pl'));
  });

  test('uses the device language when supported', () async {
    final prefs = await prefsWith({});
    final cubit = LocalizationCubit(prefs: prefs, platformLanguageCode: 'pl');
    expect(cubit.state.locale, const Locale('pl'));
  });

  test('falls back to English for unsupported languages', () async {
    final prefs = await prefsWith({PrefsKeys.language: 'de'});
    final cubit = LocalizationCubit(prefs: prefs, platformLanguageCode: 'fr');
    expect(cubit.state.locale, const Locale('en'));
  });

  test('setLocale saves the language', () async {
    final prefs = await prefsWith({});
    final cubit = LocalizationCubit(prefs: prefs, platformLanguageCode: 'en')
      ..setLocale(const Locale('pl', 'PL'));
    expect(cubit.state.locale, const Locale('pl'));
    expect(prefs.getString(PrefsKeys.language), 'pl');
  });
}
