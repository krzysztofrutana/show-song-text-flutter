import 'dart:convert';
import 'dart:isolate';

import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
import 'package:pomocnik_wokalisty/helpers/name_compare.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';

/// Thrown when an imported file is not a library backup of this app.
class InvalidBackupException implements Exception {
  const InvalidBackupException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidBackupException: $reason';
}

/// What an import changed.
class ImportResult {
  const ImportResult({
    this.songsAdded = 0,
    this.songsUpdated = 0,
    this.playlistsAdded = 0,
    this.playlistsUpdated = 0,
    this.skipped = 0,
  });

  final int songsAdded;
  final int songsUpdated;
  final int playlistsAdded;
  final int playlistsUpdated;

  /// Items left out because the library already has a different item with
  /// the same title / name.
  final int skipped;
}

/// Exports the song library (songs and playlists) to a JSON file and imports
/// it back, e.g. on a new phone.
///
/// The file holds the texts and the audio links, not the audio files and
/// recordings - their paths are valid only on the device they were made on.
class LibraryBackupService {
  LibraryBackupService({
    required this._songsRepository,
    required this._playlistsRepository,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final SongsRepository _songsRepository;
  final PlaylistsRepository _playlistsRepository;
  final DateTime Function() _now;

  static const format = 'pomocnik-wokalisty-library';
  static const version = 1;

  /// Larger files are not backups - a library of a thousand songs takes a few
  /// megabytes. Reading a huge file would only freeze or kill the app.
  static const maxFileBytes = 20 * 1024 * 1024;

  /// Hive keys (the ids) cannot be longer.
  static const _maxIdLength = 255;

  /// Suggested name of the exported file.
  String fileName() {
    final date = _now().toIso8601String().substring(0, 10);
    return 'pomocnik-wokalisty-$date.json';
  }

  String exportJson() {
    final data = {
      'format': format,
      'version': version,
      'exportedAt': _now().toUtc().toIso8601String(),
      'songs': [
        for (final song in _songsRepository.getAllSongs())
          {
            'uuid': song.uuid,
            'title': song.title,
            'author': song.author,
            'text': song.text,
            if (song.audioUrl != null) 'audioUrl': song.audioUrl,
          },
      ],
      'playlists': [
        for (final playlist in _playlistsRepository.getAllPlaylists())
          {
            'uuid': playlist.uuid,
            'name': playlist.name,
            'songsIds': playlist.songsIds,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Merges a backup into the library:
  /// * an item with the same id is updated from the file (a song keeps its
  ///   audio file and its download when the link did not change),
  /// * a song with the same title but another id is the same song - it is
  ///   kept as it is and the file's playlists point to it (also when an
  ///   update would give a song the title of another one),
  /// * a playlist with the same name but another id is kept as it is,
  /// * everything else is added.
  ///
  /// The whole file is checked before anything is written, so a damaged
  /// file never leaves a half-imported library.
  ///
  /// Throws [InvalidBackupException] when [json] is not a backup of this app
  /// or is newer than this app understands.
  Future<ImportResult> importJson(String json) async {
    if (json.length > maxFileBytes) {
      throw const InvalidBackupException('too large');
    }
    // Parsing a large file would freeze the screen.
    final backup = await Isolate.run(() => _parse(json));

    var songsAdded = 0;
    var songsUpdated = 0;
    var playlistsAdded = 0;
    var playlistsUpdated = 0;
    var skipped = 0;

    // Imported song id -> id of the song in the library.
    final songIds = <String, String>{};
    // Normalized title -> id of the library song with that title.
    final titles = {
      for (final song in _songsRepository.getAllSongs())
        _nameKey(song.title): song.uuid,
    };

    // Written at once - one update of the lists instead of one per song.
    final songsToWrite = <String, Song>{};

    for (final imported in backup.songs) {
      final existing = _songsRepository.getSong(imported.uuid);
      final sameTitleId = titles[_nameKey(imported.title)];
      if (existing != null &&
          sameTitleId != null &&
          sameTitleId != existing.uuid) {
        // The new title belongs to another song - titles stay unique.
        songIds[imported.uuid] = existing.uuid;
        skipped++;
        continue;
      }
      if (existing != null) {
        final linkChanged = existing.audioUrl != imported.audioUrl;
        songsToWrite[existing.uuid] = existing.copyWith(
          title: imported.title,
          author: imported.author,
          text: imported.text,
          audioUrl: imported.audioUrl,
          clearAudioUrl: imported.audioUrl == null,
          clearAudioCache: linkChanged,
        );
        titles.remove(_nameKey(existing.title));
        titles[_nameKey(imported.title)] = imported.uuid;
        songIds[imported.uuid] = imported.uuid;
        songsUpdated++;
        continue;
      }

      if (sameTitleId != null) {
        songIds[imported.uuid] = sameTitleId;
        skipped++;
        continue;
      }

      songsToWrite[imported.uuid] = imported;
      titles[_nameKey(imported.title)] = imported.uuid;
      songIds[imported.uuid] = imported.uuid;
      songsAdded++;
    }

    await _songsRepository.putSongs(songsToWrite.values);

    final playlistsToWrite = <String, Playlist>{};
    final playlistNames = {
      for (final playlist in _playlistsRepository.getAllPlaylists())
        _nameKey(playlist.name),
    };
    for (final imported in backup.playlists) {
      // Songs missing in both the file and the library are left out.
      final songsIds = [
        for (final id in imported.songsIds)
          ?(songIds[id] ?? _songsRepository.getSong(id)?.uuid),
      ];
      final playlist = imported.copyWith(songsIds: songsIds);

      if (_playlistsRepository.getPlaylist(imported.uuid) != null) {
        playlistsToWrite[playlist.uuid] = playlist;
        playlistsUpdated++;
        continue;
      }
      if (playlistNames.contains(_nameKey(imported.name))) {
        skipped++;
        continue;
      }
      playlistsToWrite[playlist.uuid] = playlist;
      playlistNames.add(_nameKey(imported.name));
      playlistsAdded++;
    }

    await _playlistsRepository.putPlaylists(playlistsToWrite.values);

    return ImportResult(
      songsAdded: songsAdded,
      songsUpdated: songsUpdated,
      playlistsAdded: playlistsAdded,
      playlistsUpdated: playlistsUpdated,
      skipped: skipped,
    );
  }

  /// The key under which names are the same for [isSameName].
  static String _nameKey(String name) => name.trim().toLowerCase();

  static ({List<Song> songs, List<Playlist> playlists}) _parse(String json) {
    final Object? data;
    try {
      data = jsonDecode(json);
    } on FormatException {
      throw const InvalidBackupException('not JSON');
    }
    if (data is! Map<String, dynamic> || data['format'] != format) {
      throw const InvalidBackupException('not a library backup');
    }
    final fileVersion = data['version'];
    if (fileVersion is! int || fileVersion > version) {
      throw const InvalidBackupException('unsupported version');
    }

    try {
      final songs = [
        for (final item in data['songs'] as List? ?? const [])
          Song(
            uuid: _id((item as Map)['uuid']),
            title: _name(item['title']),
            author: (item['author'] as String? ?? '').trim(),
            text: item['text'] as String? ?? '',
            audioUrl: _audioUrl(item['audioUrl'] as String?),
          ),
      ];
      final playlists = [
        for (final item in data['playlists'] as List? ?? const [])
          Playlist(
            uuid: _id((item as Map)['uuid']),
            name: _name(item['name']),
            songsIds: [
              for (final id in item['songsIds'] as List? ?? const [])
                id as String,
            ],
          ),
      ];
      return (songs: songs, playlists: playlists);
    } on TypeError {
      throw const InvalidBackupException('damaged file');
    }
  }

  static String _id(Object? value) {
    final id = value as String;
    if (id.isEmpty || id.length > _maxIdLength) {
      throw const InvalidBackupException('damaged file');
    }
    return id;
  }

  static String _name(Object? value) {
    final name = (value as String).trim();
    if (name.isEmpty) throw const InvalidBackupException('damaged file');
    return name;
  }

  /// Only links the app can play (YouTube, https) - a backup must not point
  /// the player at device files or other schemes.
  static String? _audioUrl(String? value) {
    final url = value?.trim();
    if (url == null || url.isEmpty) return null;
    return AudioUrlHelper.isPlayableLink(url) ? url : null;
  }
}
