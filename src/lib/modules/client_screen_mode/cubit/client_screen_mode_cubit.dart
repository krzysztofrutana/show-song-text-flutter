import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'client_screen_mode_state.dart';

class ClientScreenModeCubit extends Cubit<ClientScreenModeState> {
  ClientScreenModeCubit() : super(const ClientScreenInitialState());

  void setText(String text) {
    emit(ClientScreenTextReceived(text: text));
  }

  void clear() {
    emit(const ClientScreenInitialState());
  }
}
