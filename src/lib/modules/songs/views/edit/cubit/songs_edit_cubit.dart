import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/helpers/name_compare.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

part 'songs_edit_state.dart';

class SongsEditCubit extends Cubit<SongsEditState> {
  SongsEditCubit({
    required this._songsRepository,
    required this._songDeletionService,
    required this._audioDownloadService,
    required this._audioFileStorage,
    this._fileExists = _defaultFileExists,
  }) : super(const SongsEditInitial());

  final SongsRepository _songsRepository;
  final SongDeletionService _songDeletionService;
  final AudioDownloadService _audioDownloadService;
  final AudioFileStorage _audioFileStorage;
  final bool Function(String path) _fileExists;

  static bool _defaultFileExists(String path) => File(path).existsSync();
  Song? _initialSong;

  void initForm(String songId) {
    final song = _songsRepository.getSong(songId);

    if (song == null) return;

    _initialSong = song;

    emit(
      state.copyWith(
        uuid: song.uuid,
        title: song.title,
        author: song.author,
        text: song.text,
        audioUrl: song.audioUrl,
        audioFilePath: song.audioFilePath,
        isAudioCached: _isCached(song, song.audioUrl),
      ),
    );
  }

  void updateTitle(String? title) {
    emit(state.copyWith(title: title));
  }

  void updateAuthor(String? author) {
    emit(state.copyWith(author: author));
  }

  void updateText(String? text) {
    emit(state.copyWith(text: text));
  }

  void updateAudioUrl(String? audioUrl) {
    final value = audioUrl?.trim();
    if (value == null || value.isEmpty) {
      emit(state.copyWith(clearAudioUrl: true, isAudioCached: false));
    } else {
      emit(
        state.copyWith(
          audioUrl: value,
          isAudioCached: _isCached(_songsRepository.getSong(state.uuid), value),
        ),
      );
    }
  }

  void updateAudioFilePath(String? audioFilePath) {
    if (audioFilePath == null || audioFilePath.isEmpty) {
      emit(state.copyWith(clearAudioFilePath: true));
    } else {
      emit(state.copyWith(audioFilePath: audioFilePath));
    }
  }

  void updateAutovalidateMode(AutovalidateMode? autovalidateMode) {
    emit(state.copyWith(autovalidateMode: autovalidateMode));
  }

  void reset() {
    emit(const SongsEditInitial());
  }

  Future<void> save() async {
    final existingSong = _songsRepository.getSong(state.uuid);

    // A cached download is valid only for the URL it was downloaded from.
    final keepCache =
        existingSong != null &&
        state.audioFilePath == null &&
        state.audioUrl != null &&
        existingSong.audioCachedUrl == state.audioUrl;

    if (!keepCache) {
      await FileHelper.tryDelete(existingSong?.audioCachePath);
    }

    // Keep a picked file in the app's own folder - the picker's copy lives
    // in the cache, which the system may clear.
    var audioFilePath = state.audioFilePath;
    if (audioFilePath != null) {
      audioFilePath = await _audioFileStorage.store(state.uuid, audioFilePath);
    }
    if (existingSong?.audioFilePath != audioFilePath) {
      await _audioFileStorage.deleteIfStored(existingSong?.audioFilePath);
    }

    final song = Song(
      uuid: state.uuid,
      title: state.title.trim(),
      author: state.author.trim(),
      text: state.text,
      audioUrl: state.audioUrl,
      audioFilePath: audioFilePath,
      audioCachePath: keepCache ? existingSong.audioCachePath : null,
      audioCachedUrl: keepCache ? existingSong.audioCachedUrl : null,
    );
    await _songsRepository.updateSong(song);
    _initialSong = song;
    if (isClosed) return;
    emit(
      state.copyWith(
        audioFilePath: audioFilePath,
        isAudioCached: _isCached(song, song.audioUrl),
      ),
    );
  }

  /// Downloads the URL currently typed in the form (even if not saved yet)
  /// to the local cache. Returns `false` when there is nothing to download;
  /// rethrows download errors.
  Future<bool> downloadAudio() async {
    final savedSong = _songsRepository.getSong(state.uuid);
    final url = state.audioUrl;
    if (savedSong == null || url == null || state.isDownloadingAudio) {
      return false;
    }

    emit(state.copyWith(isDownloadingAudio: true));
    try {
      final success = await _audioDownloadService.downloadAudio(
        savedSong.copyWith(audioUrl: url),
      );
      return success;
    } finally {
      if (!isClosed) {
        emit(
          state.copyWith(
            isDownloadingAudio: false,
            isAudioCached: _isCached(
              _songsRepository.getSong(state.uuid),
              state.audioUrl,
            ),
          ),
        );
      }
    }
  }

  /// Whether the cache of [song] holds a download of [url].
  bool _isCached(Song? song, String? url) {
    final cachePath = song?.audioCachePath;
    return url != null &&
        song?.audioCachedUrl == url &&
        cachePath != null &&
        _fileExists(cachePath);
  }

  /// Song titles must be unique - the edited song itself excluded.
  bool isTitleTaken(String title) => _songsRepository.getAllSongs().any(
    (song) => song.uuid != state.uuid && isSameName(song.title, title),
  );

  Future<void> delete() async {
    await _songDeletionService.deleteSong(state.uuid);
  }

  bool get isModified =>
      _initialSong == null ||
      state.author != _initialSong!.author ||
      state.title != _initialSong!.title ||
      state.text != _initialSong!.text ||
      state.audioUrl != _initialSong!.audioUrl ||
      state.audioFilePath != _initialSong!.audioFilePath;
}
