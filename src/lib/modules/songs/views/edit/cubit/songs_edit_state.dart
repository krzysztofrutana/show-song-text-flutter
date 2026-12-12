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
    this.isImportingAudio = false,
    this.isAudioFileMissing = false,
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

  /// A picked audio file is being copied into the app.
  final bool isImportingAudio;

  /// [audioFilePath] points to a file that no longer exists.
  final bool isAudioFileMissing;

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
    bool? isImportingAudio,
    bool? isAudioFileMissing,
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
      isImportingAudio: isImportingAudio ?? this.isImportingAudio,
      isAudioFileMissing: isAudioFileMissing ?? this.isAudioFileMissing,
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
    isImportingAudio,
    isAudioFileMissing,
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
