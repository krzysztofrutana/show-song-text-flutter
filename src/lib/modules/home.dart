import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/readable_width.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/help/views/help_view.dart';
import 'package:pomocnik_wokalisty/modules/navigations/drawer/bloc/navigation_drawer_bloc.dart';
import 'package:pomocnik_wokalisty/modules/navigations/drawer/navigation_drawer.dart';
import 'package:pomocnik_wokalisty/modules/playlists/list/playlists_list_view.dart';
import 'package:pomocnik_wokalisty/modules/presentation_settings/views/presentation_settings_view.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/songs_list_view.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return BlocBuilder<NavigationDrawerBloc, NavigationDrawerState>(
      builder: (BuildContext context, NavigationDrawerState state) => SafeArea(
        top: false,
        child: Scaffold(
          drawer: const MyNavigationDrawer(),
          appBar: AppBar(
            title: Text(_getTextForItem(state.navigationPage, localizations)),
          ),
          body: ReadableWidth(child: _bodyForState(state)),
        ),
      ),
    );
  }
}

String _getTextForItem(
  NavigationPage navigationPage,
  AppLocalizations localizations,
) {
  return switch (navigationPage) {
    NavigationPage.songsList => localizations.songsList,
    NavigationPage.playlistList => localizations.playlists,
    NavigationPage.serverSettings => localizations.presentationSettings,
    NavigationPage.help => localizations.help,
  };
}

Widget _bodyForState(NavigationDrawerState state) {
  return switch (state.navigationPage) {
    NavigationPage.songsList => const SongsList(),
    NavigationPage.playlistList => const PlaylistsList(),
    NavigationPage.serverSettings => const PresentationSettings(),
    NavigationPage.help => const HelpView(),
  };
}

/// The home route: [Home] with a confirmation before leaving the app.
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop) {
          return;
        }
        final shouldPop = await _showBackDialog(context) ?? false;
        if (context.mounted && shouldPop) {
          SystemNavigator.pop();
        }
      },
      child: const Home(),
    );
  }

  Future<bool?> _showBackDialog(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations.exitApplication),
          content: Text(localizations.areYouSureYouWantToLeaveTheApplication),
          actions: <Widget>[
            TextButton(
              style: TextButton.styleFrom(
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
              child: Text(localizations.cancel),
              onPressed: () {
                Navigator.pop(context, false);
              },
            ),
            TextButton(
              style: TextButton.styleFrom(
                textStyle: Theme.of(context).textTheme.labelLarge,
              ),
              child: Text(localizations.leave),
              onPressed: () {
                Navigator.pop(context, true);
              },
            ),
          ],
        );
      },
    );
  }
}
