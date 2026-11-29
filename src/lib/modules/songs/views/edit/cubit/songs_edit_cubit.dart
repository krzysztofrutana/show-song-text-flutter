import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/injection_container.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';

part 'songs_edit_state.dart';

class SongsEditCubit extends Cubit<SongsEditState> {
  SongsEditCubit({SongsRepository? songsRepository, this._songDeletionService})
    : _songsRepository = songsRepository ?? sl<SongsRepository>(),
      super(const SongsEditInitial());

  final SongsRepository _songsRepository;
  final SongDeletionService? _songDeletionService;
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
      emit(state.copyWith(clearAudioUrl: true));
    } else {
      emit(state.copyWith(audioUrl: value));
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

    final song = Song(
      uuid: state.uuid,
      title: state.title,
      author: state.author,
      text: state.text,
      audioUrl: state.audioUrl,
      audioFilePath: state.audioFilePath,
      audioCachePath: keepCache ? existingSong.audioCachePath : null,
      audioCachedUrl: keepCache ? existingSong.audioCachedUrl : null,
    );
    await _songsRepository.updateSong(song);
    _initialSong = song;
  }

  Future<void> delete() async {
    await (_songDeletionService ?? sl<SongDeletionService>()).deleteSong(
      state.uuid,
    );
  }

  bool get isModified =>
      _initialSong == null ||
      state.author != _initialSong!.author ||
      state.title != _initialSong!.title ||
      state.text != _initialSong!.text ||
      state.audioUrl != _initialSong!.audioUrl ||
      state.audioFilePath != _initialSong!.audioFilePath;
}
