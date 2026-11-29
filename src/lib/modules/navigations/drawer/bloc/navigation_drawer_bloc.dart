import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'navigation_drawer_event.dart';
part 'navigation_drawer_state.dart';

class NavigationDrawerBloc
    extends Bloc<NavigationDrawerEvent, NavigationDrawerState> {
  NavigationDrawerBloc()
    : super(const NavigationDrawerState(NavigationPage.songsList)) {
    on<NavigateToEvent>((event, emit) {
      emit(NavigationDrawerState(event.navigateTo));
    });
  }
}
