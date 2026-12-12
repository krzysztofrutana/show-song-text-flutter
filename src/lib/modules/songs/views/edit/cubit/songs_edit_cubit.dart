import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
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

  /// A download of a URL typed in the form but not saved yet. It becomes the
  /// song's cache when the song is saved with this URL, otherwise it is
  /// deleted.
  CachedAudio? _pendingCache;

  /// A picked document copied into the app but not saved with the song yet.
  /// Deleted unless the song is saved with it.
  String? _pendingFile;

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
        isAudioCached: _isSavedCacheOf(song, song.audioUrl),
        isAudioFileMissing: _isMissing(song.audioFilePath),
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
      emit(state.copyWith(audioUrl: value, isAudioCached: _isCached(value)));
    }
  }

  void updateAudioFilePath(String? audioFilePath) {
    if (audioFilePath == null || audioFilePath.isEmpty) {
      emit(state.copyWith(clearAudioFilePath: true, isAudioFileMissing: false));
    } else {
      emit(
        state.copyWith(
          audioFilePath: audioFilePath,
          isAudioFileMissing: _isMissing(audioFilePath),
        ),
      );
    }
  }

  /// Copies a picked document that has no file path (on Android a
  /// `content://` URI, readable only while the app runs) into the app and
  /// selects the copy. Rethrows copy errors.
  Future<void> importAudioFile(
    Stream<List<int>> data, {
    String? fileName,
  }) async {
    if (state.isImportingAudio) return;
    emit(state.copyWith(isImportingAudio: true));
    try {
      final path = await _audioFileStorage.storeStream(
        state.uuid,
        data,
        fileName: fileName,
      );
      if (isClosed) {
        await _audioFileStorage.deleteIfStored(path);
        return;
      }
      final previous = _pendingFile;
      if (previous != null) await _audioFileStorage.deleteIfStored(previous);
      _pendingFile = path;
      updateAudioFilePath(path);
    } finally {
      if (!isClosed) emit(state.copyWith(isImportingAudio: false));
    }
  }

  bool _isMissing(String? path) => path != null && !_fileExists(path);

  void updateAutovalidateMode(AutovalidateMode? autovalidateMode) {
    emit(state.copyWith(autovalidateMode: autovalidateMode));
  }

  void reset() {
    emit(const SongsEditInitial());
  }

  /// Saves the form. Fallible steps (copying a picked file, writing the song)
  /// come first; files the song no longer uses are deleted only after the
  /// song is written, so a failed save loses nothing.
  Future<void> save() async {
    final existingSong = _songsRepository.getSong(state.uuid);
    final url = state.audioUrl;

    // A picked file takes priority over the link - a cache is kept only
    // without a file, and only for the URL it was downloaded from.
    final pending = _pendingCache;
    final CachedAudio? cache;
    if (state.audioFilePath != null || url == null) {
      cache = null;
    } else if (pending != null && pending.url == url) {
      cache = pending;
    } else if (existingSong?.audioCachePath case final path?
        when existingSong!.audioCachedUrl == url) {
      cache = CachedAudio(path: path, url: url);
    } else {
      cache = null;
    }

    // Keep a picked file in the app's own folder - the picker's copy lives
    // in the cache, which the system may clear.
    var audioFilePath = state.audioFilePath;
    if (audioFilePath != null) {
      audioFilePath = await _audioFileStorage.store(state.uuid, audioFilePath);
    }

    final song = Song(
      uuid: state.uuid,
      title: state.title.trim(),
      author: state.author.trim(),
      text: state.text,
      audioUrl: url,
      audioFilePath: audioFilePath,
      audioCachePath: cache?.path,
      audioCachedUrl: cache?.url,
    );
    try {
      await _songsRepository.updateSong(song);
    } catch (_) {
      if (audioFilePath != state.audioFilePath) {
        await _audioFileStorage.deleteIfStored(audioFilePath);
      }
      rethrow;
    }

    if (existingSong?.audioCachePath != cache?.path) {
      await FileHelper.tryDelete(existingSong?.audioCachePath);
    }
    if (pending != null && pending.path != cache?.path) {
      await FileHelper.tryDelete(pending.path);
    }
    _pendingCache = null;
    final pendingFile = _pendingFile;
    _pendingFile = null;
    if (pendingFile != null && pendingFile != audioFilePath) {
      await _audioFileStorage.deleteIfStored(pendingFile);
    }
    if (existingSong?.audioFilePath != audioFilePath) {
      await _audioFileStorage.deleteIfStored(existingSong?.audioFilePath);
    }

    _initialSong = song;
    if (isClosed) return;
    emit(
      state.copyWith(
        audioFilePath: audioFilePath,
        isAudioCached: _isCached(song.audioUrl),
        isAudioFileMissing: _isMissing(audioFilePath),
      ),
    );
  }

  /// Downloads the URL currently typed in the form (even if not saved yet)
  /// to the local cache. Returns `false` when there is nothing to download;
  /// rethrows download errors.
  Future<bool> downloadAudio() async {
    final savedSong = _songsRepository.getSong(state.uuid);
    final url = state.audioUrl;
    if (savedSong == null ||
        url == null ||
        !AudioUrlHelper.isPlayableLink(url) ||
        state.isDownloadingAudio) {
      return false;
    }

    emit(state.copyWith(isDownloadingAudio: true));
    try {
      final cached = await _audioDownloadService.downloadAudio(
        savedSong.copyWith(audioUrl: url),
      );
      if (cached == null) return false;
      // Not stored in the saved song - its URL differs from the typed one.
      if (_songsRepository.getSong(state.uuid)?.audioCachePath != cached.path) {
        await FileHelper.tryDelete(_pendingCache?.path);
        _pendingCache = cached;
      }
      return true;
    } finally {
      if (!isClosed) {
        emit(
          state.copyWith(
            isDownloadingAudio: false,
            isAudioCached: _isCached(state.audioUrl),
          ),
        );
      }
    }
  }

  /// Whether [url] is downloaded - for the saved song or waiting for a save.
  bool _isCached(String? url) {
    final pending = _pendingCache;
    if (url != null &&
        pending != null &&
        pending.url == url &&
        _fileExists(pending.path)) {
      return true;
    }
    return _isSavedCacheOf(_songsRepository.getSong(state.uuid), url);
  }

  /// Whether the cache of [song] holds a download of [url].
  bool _isSavedCacheOf(Song? song, String? url) {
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

  @override
  Future<void> close() async {
    // A download of a URL that was never saved is not needed any more.
    final pending = _pendingCache;
    _pendingCache = null;
    if (pending != null) await FileHelper.tryDelete(pending.path);
    // So is a picked file the song was not saved with.
    final pendingFile = _pendingFile;
    _pendingFile = null;
    if (pendingFile != null) {
      await _audioFileStorage.deleteIfStored(pendingFile);
    }
    return super.close();
  }

  bool get isModified =>
      _initialSong == null ||
      state.author != _initialSong!.author ||
      state.title != _initialSong!.title ||
      state.text != _initialSong!.text ||
      state.audioUrl != _initialSong!.audioUrl ||
      state.audioFilePath != _initialSong!.audioFilePath;
}
