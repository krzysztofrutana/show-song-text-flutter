part of 'presentation_settings_cubit.dart';

class PresentationSettingsStateBase extends Equatable {
  const PresentationSettingsStateBase({
    required this.autovalidateMode,
    required this.fontSize,
  });

  final String fontSize;
  final AutovalidateMode autovalidateMode;

  PresentationSettingsStateBase copyWith({
    AutovalidateMode? autovalidateMode,
    String? fontSize,
  }) {
    return PresentationSettingsStateBase(
      autovalidateMode: autovalidateMode ?? this.autovalidateMode,
      fontSize: fontSize ?? this.fontSize,
    );
  }

  @override
  List<Object?> get props => [fontSize, autovalidateMode];
}

final class PresentationSettingsInitial extends PresentationSettingsStateBase {
  const PresentationSettingsInitial()
    : super(autovalidateMode: AutovalidateMode.disabled, fontSize: '15');
}
