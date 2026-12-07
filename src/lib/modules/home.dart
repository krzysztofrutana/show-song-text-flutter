import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
