part of 'client_screen_mode_cubit.dart';

class ClientScreenModeState extends Equatable {
  const ClientScreenModeState({required this.text});

  final String text;

  ClientScreenModeState copyWith({String? text}) {
    return ClientScreenModeState(text: text ?? this.text);
  }

  @override
  List<Object?> get props => [text];
}

final class ClientScreenInitialState extends ClientScreenModeState {
  const ClientScreenInitialState() : super(text: '');
}

final class ClientScreenTextReceived extends ClientScreenModeState {
  const ClientScreenTextReceived({required super.text});
}
