part of 'navigation_drawer_bloc.dart';

class NavigationDrawerState extends Equatable {
  const NavigationDrawerState(this.navigationPage);

  final NavigationPage navigationPage;

  @override
  List<Object?> get props => [navigationPage];
}

/// Pages shown inside [Home]. Screens pushed on top of it (song edit,
/// client mode, ...) are not listed here.
enum NavigationPage { songsList, playlistList, serverSettings, help }
