import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/injection_container.dart';
import 'package:pomocnik_wokalisty/modules/client_screen_mode/cubit/client_screen_mode_cubit.dart';
import 'package:pomocnik_wokalisty/modules/localization/bloc/localization_cubit.dart';
import 'package:pomocnik_wokalisty/modules/navigations/drawer/bloc/navigation_drawer_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/bloc/add_playlist_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/list/partials/list/bloc/playlists_list_component_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/cubit/song_search_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/bloc/songs_list_component_bloc.dart';
import 'package:pomocnik_wokalisty/modules/theme/bloc/theme_cubit.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/client_cubit/client_cubit.dart';
import 'package:pomocnik_wokalisty/socket_connection/cubit/server_cubit/server_cubit.dart';
import 'package:pomocnik_wokalisty/webscraping/sources/tekstowo_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Composition root of the widget tree.
///
/// Exposes the services from the [sl] container to widgets (read them with
/// `context.read<T>()`) and creates the app-wide blocs with explicit
/// constructor dependencies. This is the only place that reads [sl].
class AppDependencies extends StatelessWidget {
  const AppDependencies({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SharedPreferences>.value(value: sl()),
        RepositoryProvider<SongsRepository>.value(value: sl()),
        RepositoryProvider<PlaylistsRepository>.value(value: sl()),
        RepositoryProvider<RecordingsRepository>.value(value: sl()),
        RepositoryProvider<SongDeletionService>.value(value: sl()),
        RepositoryProvider<AudioDownloadService>.value(value: sl()),
        RepositoryProvider<RecordingService>.value(value: sl()),
        RepositoryProvider<InterstitialAdService>.value(value: sl()),
        RepositoryProvider<TekstowoService>.value(value: sl()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => LocalizationCubit(prefs: sl())),
          BlocProvider(create: (_) => ThemeCubit(prefs: sl())),
          BlocProvider(create: (_) => NavigationDrawerBloc()),
          BlocProvider(
            create: (_) => SongsListComponentBloc(
              songsRepository: sl(),
              songDeletionService: sl(),
              prefs: sl(),
            ),
          ),
          BlocProvider(
            create: (_) =>
                PlaylistsListComponentBloc(playlistsRepository: sl()),
          ),
          BlocProvider(
            create: (_) => AddPlaylistBloc(playlistsRepository: sl()),
          ),
          BlocProvider(create: (_) => ServerCubit(server: sl())),
          BlocProvider(
            create: (_) => ClientCubit(client: sl(), prefs: sl()),
          ),
          BlocProvider(
            create: (_) => PresentationBloc(
              songsRepository: sl(),
              playlistsRepository: sl(),
            ),
          ),
          BlocProvider(create: (_) => ClientScreenModeCubit()),
          BlocProvider(create: (_) => SongSearchCubit(tekstowoService: sl())),
        ],
        child: child,
      ),
    );
  }
}
