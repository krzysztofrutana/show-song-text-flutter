import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';

/// Keeps audio files picked from the device in the app's documents folder.
///
/// The file picker hands over a copy in the app cache, which the system may
/// clear when storage runs low - a song would silently lose its audio. A
/// picked file is therefore copied here when the song is saved.
class AudioFileStorage {
  AudioFileStorage({Future<Directory> Function()? directory})
    : _directory = directory ?? _defaultDirectory;

  final Future<Directory> Function() _directory;

  /// Whether [path] is a file kept by this storage.
  Future<bool> isStored(String path) async {
    final dir = await _directory();
    return path.startsWith('${dir.path}${Platform.pathSeparator}');
  }

  /// Copies the audio file at [sourcePath] for the song [songId] and returns
  /// the path of the copy. Returns [sourcePath] unchanged when it is already
  /// stored here.
  Future<String> store(String songId, String sourcePath) async {
    if (await isStored(sourcePath)) return sourcePath;
    final target = await _newTarget(songId, _extension(sourcePath));
    await File(sourcePath).copy(target);
    return target;
  }

  /// Writes [data] - a picked document without a file path, such as an
  /// Android `content://` URI, whose access ends with the app process - as
  /// the audio file of [songId] and returns its path. [fileName] gives the
  /// extension. A failed write leaves no partial file behind.
  Future<String> storeStream(
    String songId,
    Stream<List<int>> data, {
    String? fileName,
  }) async {
    final target = await _newTarget(
      songId,
      fileName == null ? '' : _extension(fileName),
    );
    final sink = File(target).openWrite();
    try {
      await sink.addStream(data);
      await sink.close();
    } catch (_) {
      await sink.close().catchError((Object _) {});
      await FileHelper.tryDelete(target);
      rethrow;
    }
    return target;
  }

  Future<String> _newTarget(String songId, String extension) async {
    final dir = await _directory();
    if (!await dir.exists()) await dir.create(recursive: true);
    // A new name for every copy - the previous file may still be played.
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return '${dir.path}/$songId-$stamp$extension';
  }

  /// Deletes [path] if it is a file kept by this storage - files elsewhere
  /// belong to the user.
  Future<void> deleteIfStored(String? path) async {
    if (path == null || !await isStored(path)) return;
    await FileHelper.tryDelete(path);
  }

  /// Copies audio files of songs saved before this storage existed, while the
  /// picker's cached copies still exist.
  Future<void> migrate(SongsRepository songsRepository) async {
    for (final song in songsRepository.getAllSongs()) {
      final path = song.audioFilePath;
      if (path == null) continue;
      try {
        if (await isStored(path) || !await File(path).exists()) continue;
        final stored = await store(song.uuid, path);
        // Re-read the song - the user may have edited or deleted it while
        // the file was copied.
        final current = songsRepository.getSong(song.uuid);
        if (current == null || current.audioFilePath != path) {
          await deleteIfStored(stored);
          continue;
        }
        await songsRepository.updateSong(
          current.copyWith(audioFilePath: stored),
        );
      } catch (error, stackTrace) {
        ErrorReporting.report(error, stackTrace);
      }
    }
  }

  static final _plainExtension = RegExp(r'^\.[A-Za-z0-9]{1,10}$');

  static String _extension(String path) {
    final name = path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final extension = dot > 0 ? name.substring(dot) : '';
    // Names of picked documents come from other apps - keep plain ones only.
    return _plainExtension.hasMatch(extension) ? extension : '';
  }

  static Future<Directory> _defaultDirectory() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory('${documents.path}/audio');
  }
}
