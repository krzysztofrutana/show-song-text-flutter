import 'package:hive_ce_flutter/adapters.dart';
import 'package:pomocnik_wokalisty/helpers/box_watch.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';

class RecordingsRepository {
  RecordingsRepository({Box<Recording>? box})
    : _box = box ?? DataCollections.recordings();

  final Box<Recording> _box;

  List<Recording> getAllRecordings() {
    return _box.values.toList();
  }

  List<Recording> getBySongUuid(String songUuid) {
    final result = _box.values.where((r) => r.songUuid == songUuid).toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  /// Recordings of [songUuid] (newest first), re-emitted after every change.
  Stream<List<Recording>> watchBySongUuid(String songUuid) =>
      _box.watchQuery(() => getBySongUuid(songUuid));

  Future<void> addRecording(Recording recording) async {
    await _box.put(recording.uuid, recording);
  }

  Future<void> deleteRecording(String uuid) async {
    await _box.delete(uuid);
  }

  Future<void> deleteBySongUuid(String songUuid) =>
      deleteBySongUuids({songUuid});

  /// Deletes the recordings of all [songUuids] in one write.
  Future<void> deleteBySongUuids(Set<String> songUuids) async {
    final keys = _box.values
        .where((r) => songUuids.contains(r.songUuid))
        .map((r) => r.uuid)
        .toList();
    if (keys.isEmpty) return;
    await _box.deleteAll(keys);
  }
}
