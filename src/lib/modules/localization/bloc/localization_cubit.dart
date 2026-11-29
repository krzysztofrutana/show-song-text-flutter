import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:pomocnik_wokalisty/injection_container.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'localization_state.dart';

class LocalizationCubit extends Cubit<LocalizationState> {
  LocalizationCubit({SharedPreferences? prefs, String? platformLanguageCode})
    : _prefs = prefs ?? sl<SharedPreferences>(),
      super(
        LocalizationState(
          _initialLocale(
            prefs ?? sl<SharedPreferences>(),
            platformLanguageCode ??
                PlatformDispatcher.instance.locale.languageCode,
          ),
        ),
      );

  static const String fallbackLanguageCode = 'en';

  final SharedPreferences _prefs;

  static bool isSupported(String languageCode) => AppLocalizations
      .supportedLocales
      .any((locale) => locale.languageCode == languageCode);

  /// The saved language, otherwise the device language when the app supports
  /// it, otherwise English.
  static Locale _initialLocale(
    SharedPreferences prefs,
    String platformLanguageCode,
  ) {
    final saved = prefs.getString(PrefsKeys.language);
    if (saved != null && isSupported(saved)) return Locale(saved);
    if (isSupported(platformLanguageCode)) return Locale(platformLanguageCode);
    return const Locale(fallbackLanguageCode);
  }

  void setLocale(Locale locale) {
    if (!isSupported(locale.languageCode)) return;
    _prefs.setString(PrefsKeys.language, locale.languageCode);
    emit(LocalizationState(Locale(locale.languageCode)));
  }
}
