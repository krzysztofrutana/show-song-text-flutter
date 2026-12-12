import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/prefs_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'presentation_settings_state.dart';

class PresentationSettingsCubit extends Cubit<PresentationSettingsStateBase> {
  PresentationSettingsCubit({required this._prefs})
    : super(const PresentationSettingsInitial());

  final SharedPreferences _prefs;

  void initSettings() {
    final fontSize =
        _prefs.getInt(PrefsKeys.fontSize) ?? PrefsKeys.defaultFontSize;

    // The horizontal text mode was withdrawn - drop the stale setting.
    if (_prefs.containsKey(PrefsKeys.legacyTextScrollMode)) {
      _prefs.remove(PrefsKeys.legacyTextScrollMode);
    }

    emit(state.copyWith(fontSize: fontSize.toString()));
  }

  Future<void> setFontSize(String fontSize) async {
    final value = int.tryParse(fontSize);
    if (value == null ||
        value < PrefsKeys.minFontSize ||
        value > PrefsKeys.maxFontSize) {
      return;
    }

    await _prefs.setInt(PrefsKeys.fontSize, value);
    if (!isClosed) emit(state.copyWith(fontSize: fontSize));
  }

  void updateAutovalidateMode(AutovalidateMode? autovalidateMode) {
    emit(state.copyWith(autovalidateMode: autovalidateMode));
  }
}
