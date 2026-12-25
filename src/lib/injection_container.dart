import 'package:get_it/get_it.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';
import 'package:pomocnik_wokalisty/services/library_backup_service.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';
import 'package:pomocnik_wokalisty/services/youtube_audio_resolver.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/network_monitor.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_client.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/socket_server.dart';
import 'package:pomocnik_wokalisty/webscraping/sources/tekstowo_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service container. Only the composition root (`main.dart`) reads from it -
/// everything below gets its dependencies through constructors or, in
/// widgets, through `context.read` (see `AppDependencies`).
final sl = GetIt.instance;

Future<void> init() async {
  // External
  sl.registerLazySingleton<SharedPreferences>(() => LocalStorage.instance);

  // Repositories
  sl.registerLazySingleton(() => SongsRepository());
  sl.registerLazySingleton(() => PlaylistsRepository());
  sl.registerLazySingleton(() => RecordingsRepository());

  // Services
  sl.registerLazySingleton(
    () => SongDeletionService(
      songsRepository: sl(),
      playlistsRepository: sl(),
      recordingsRepository: sl(),
      audioFileStorage: sl(),
    ),
  );
  sl.registerLazySingleton(() => AudioFileStorage());
  sl.registerLazySingleton(
    () =>
        LibraryBackupService(songsRepository: sl(), playlistsRepository: sl()),
  );
  sl.registerLazySingleton(() => YoutubeAudioResolver());
  sl.registerLazySingleton(
    () =>
        AudioDownloadService(songsRepository: sl(), youtubeAudioResolver: sl()),
  );
  // A singleton - only one recording may run at a time in the whole app.
  sl.registerLazySingleton(() => RecordingService(recordingsRepository: sl()));
  sl.registerLazySingleton(() => TekstowoService());
  sl.registerLazySingleton(() => Server());
  sl.registerLazySingleton(() => NetworkMonitor());
  // One preloaded interstitial and one show counter for the whole app.
  sl.registerLazySingleton(() => InterstitialAdService());
  sl.registerLazySingleton(() => Client());
}
