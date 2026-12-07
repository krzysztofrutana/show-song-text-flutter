part of 'songs_edit_cubit.dart';

class SongsEditState extends Equatable {
  const SongsEditState({
    required this.autovalidateMode,
    required this.uuid,
    required this.author,
    required this.title,
    required this.text,
    required this.key,
    this.audioUrl,
    this.audioFilePath,
    this.isAudioCached = false,
    this.isDownloadingAudio = false,
  });

  final AutovalidateMode autovalidateMode;
  final String uuid;
  final String author;
  final String title;
  final String text;
  final String key;
  final String? audioUrl;
  final String? audioFilePath;

  /// The typed [audioUrl] is already downloaded to the local cache.
  final bool isAudioCached;
  final bool isDownloadingAudio;

  SongsEditState copyWith({
    AutovalidateMode? autovalidateMode,
    String? uuid,
    String? author,
    String? title,
    String? text,
    String? key,
    String? audioUrl,
    String? audioFilePath,
    bool clearAudioUrl = false,
    bool clearAudioFilePath = false,
    bool? isAudioCached,
    bool? isDownloadingAudio,
  }) {
    return SongsEditState(
      autovalidateMode: autovalidateMode ?? this.autovalidateMode,
      uuid: uuid ?? this.uuid,
      author: author ?? this.author,
      title: title ?? this.title,
      text: text ?? this.text,
      key: key ?? this.key,
      audioUrl: clearAudioUrl ? null : audioUrl ?? this.audioUrl,
      audioFilePath: clearAudioFilePath
          ? null
          : audioFilePath ?? this.audioFilePath,
      isAudioCached: isAudioCached ?? this.isAudioCached,
      isDownloadingAudio: isDownloadingAudio ?? this.isDownloadingAudio,
    );
  }

  @override
  List<Object?> get props => [
    autovalidateMode,
    uuid,
    author,
    title,
    text,
    key,
    audioUrl,
    audioFilePath,
    isAudioCached,
    isDownloadingAudio,
  ];
}

final class SongsEditInitial extends SongsEditState {
  const SongsEditInitial()
    : super(
        autovalidateMode: AutovalidateMode.disabled,
        uuid: '',
        author: '',
        title: '',
        text: '',
        key: '',
        audioUrl: null,
        audioFilePath: null,
      );
}
