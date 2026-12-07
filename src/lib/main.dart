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
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/localization/bloc/localization_cubit.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_cubit.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_state.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorReporting.install();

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

  runApp(const MyApp());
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
                localizationsDelegates: AppLocalizations.localizationsDelegates,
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
