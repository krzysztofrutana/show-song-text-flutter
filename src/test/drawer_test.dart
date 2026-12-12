import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pomocnik_wokalisty/modules/navigations/drawer/bloc/navigation_drawer_bloc.dart';

void main() {
  blocTest<NavigationDrawerBloc, NavigationDrawerState>(
    'navigating to a page makes it the current one',
    build: () => NavigationDrawerBloc(),
    act: (bloc) async => bloc.add(NavigateToEvent(NavigationPage.help)),
    expect: () => [isA<NavigationDrawerState>()],
    verify: (bloc) async {
      expect(bloc.state.navigationPage, NavigationPage.help);
    },
  );
}
