part of 'navigation_drawer_bloc.dart';

sealed class NavigationDrawerEvent {}

class NavigateToEvent extends NavigationDrawerEvent {
  NavigateToEvent(this.navigateTo);

  final NavigationPage navigateTo;
}
