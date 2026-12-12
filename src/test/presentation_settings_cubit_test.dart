import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/modules/presentation_settings/cubit/presentation_settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late PresentationSettingsCubit cubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    cubit = PresentationSettingsCubit(prefs: prefs)..initSettings();
  });

  tearDown(() => cubit.close());

  test('stores a font size within the limits', () async {
    await cubit.setFontSize('40');

    expect(prefs.getInt(PrefsKeys.fontSize), 40);
    expect(cubit.state.fontSize, '40');
  });

  test('ignores font sizes outside the limits', () async {
    await cubit.setFontSize('${PrefsKeys.minFontSize - 1}');
    await cubit.setFontSize('${PrefsKeys.maxFontSize + 1}');

    expect(prefs.getInt(PrefsKeys.fontSize), isNull);
  });
}
