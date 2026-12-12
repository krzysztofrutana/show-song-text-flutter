/// Mocks of the app's repositories and services shared by the tests.
library;

import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

class MockRecordingsRepository extends Mock implements RecordingsRepository {}

class MockRecordingService extends Mock implements RecordingService {}

class MockSongDeletionService extends Mock implements SongDeletionService {}

class MockAudioFileStorage extends Mock implements AudioFileStorage {}

class MockAudioDownloadService extends Mock implements AudioDownloadService {}
