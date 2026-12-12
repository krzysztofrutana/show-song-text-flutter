import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pomocnik_wokalisty/modules/client_screen_mode/cubit/client_screen_mode_cubit.dart';
import 'package:pomocnik_wokalisty/modules/client_screen_mode/views/client_screen_mode.dart';
import 'package:pomocnik_wokalisty/modules/home.dart';
import 'package:pomocnik_wokalisty/modules/initialize_screen.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/playlist_edit.dart';
import 'package:pomocnik_wokalisty/modules/presentation/views/presentation_view.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/add/songs_add.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/songs_edit.dart';

/// Paths of the app's screens. Navigate with `context.push(AppRoutes.x)`;
/// dialogs keep using `showDialog` / `Navigator.pop`.
abstract final class AppRoutes {
  /// Consent flow and ads initialization, shown on start.
  static const initialize = '/init';

  /// Songs, playlists, settings and help (switched from the drawer).
  static const home = '/';
  static const newSong = '/songs/new';
  static String song(String id) => '/songs/$id';
  static String playlist(String id) => '/playlists/$id';

  /// Shows the songs set in `PresentationBloc` just before navigating.
  static const presentation = '/presentation';

  /// Display mode that shows the text sent by another device.
  static const client = '/client';
}

/// Creates the app's router. Each call returns a new router, so tests can
/// start from a clean navigation state.
GoRouter createAppRouter({String initialLocation = AppRoutes.initialize}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.initialize,
        builder: (_, _) => const InitializeScreen(),
      ),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const MyHomePage()),
      // Must stay before '/songs/:id', so "new" is not read as an id.
      GoRoute(path: AppRoutes.newSong, builder: (_, _) => const SongsAdd()),
      GoRoute(
        path: '/songs/:id',
        builder: (_, state) => SongsEdit(songId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/playlists/:id',
        builder: (_, state) =>
            PlaylistEdit(playlistId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.presentation,
        builder: (_, _) => const PresentationView(),
      ),
      GoRoute(
        path: AppRoutes.client,
        builder: (_, _) => BlocProvider(
          create: (_) => ClientScreenModeCubit(),
          child: const ClientScreenMode(),
        ),
      ),
    ],
  );
}

/// The router of the running app - kept for the whole app lifetime, so
/// rebuilding `MaterialApp` (theme or language change) keeps the stack.
final appRouter = createAppRouter();
