import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/app_dependencies.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/injection_container.dart' as di;
import 'package:pomocnik_wokalisty/l10n/app_localizations_delegates.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/localization/bloc/localization_cubit.dart';
import 'package:pomocnik_wokalisty/modules/startup_error_screen.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_cubit.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_state.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorReporting.install();
  await _start();
}

/// Opens the stored data and starts the app. When that fails, an error
/// screen with "Try again" is shown - not a launch screen forever.
Future<void> _start() async {
  try {
    await _init();
  } catch (error, stackTrace) {
    ErrorReporting.report(error, stackTrace, fatal: true);
    runApp(const StartupErrorApp(onRetry: _start));
    return;
  }
  runApp(const MyApp());
}

Future<void> _init() async {
  // A retry starts from a clean container.
  await di.sl.reset();

  await DataCollections.initCollections();
  await LocalStorage.init();
  await di.init();
  // Moves audio files picked before they were kept in the app's folder -
  // in the background, it only touches songs with such files.
  unawaited(di.sl<AudioFileStorage>().migrate(di.sl()));

  await FullScreenHelper.init();
  WakelockHelper.init();
  // Mobile Ads SDK is initialized in InitializeScreen, after the user's
  // consent has been gathered (AdMobInitializationHelper).
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppDependencies(
      child: BlocBuilder<LocalizationCubit, LocalizationState>(
        builder: (context, localizationState) {
          return BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, themeState) {
              return MaterialApp.router(
                locale: localizationState.locale,
                debugShowCheckedModeBanner: false,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                onGenerateTitle: (ctx) {
                  return AppLocalizations.of(ctx)!.singersAssistant;
                },
                themeMode: themeState.themeMode,
                theme: AppTheme.light(),
                darkTheme: AppTheme.dark(),
                routerConfig: appRouter,
              );
            },
          );
        },
      ),
    );
  }
}
