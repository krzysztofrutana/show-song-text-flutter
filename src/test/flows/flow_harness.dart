/// Starts the real app for the user flows in `app_flows.dart`.
///
/// The same flows run in two places:
/// - `test/app_flow_test.dart` - a widget test, run by `flutter test` and
///   the CI; platform plugins (full screen, wakelock, connectivity) are
///   faked,
/// - `integration_test/app_test.dart` - on an emulator or a device, with the
///   real plugins: `flutter test integration_test --no-uninstall -d <id>`.
///
/// Both use the real repositories, services, blocs, router and screens. The
/// database lives in memory and the preferences are mocked, so a run on a
/// device never touches the data stored there. Only what needs a person or
/// the network is replaced: the microphone (a recorder that writes an empty
/// file), the system file dialogs ([FakeFilePicker]), interstitial ads (they
/// would cover the screen) and tekstowo.pl. Files go to a temporary folder.
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/app_dependencies.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/data_collections.dart';
import 'package:pomocnik_wokalisty/helpers/full_screen_helper.dart';
import 'package:pomocnik_wokalisty/helpers/local_storage.dart';
import 'package:pomocnik_wokalisty/helpers/wakelock_helper.dart';
import 'package:pomocnik_wokalisty/hive_registrar.g.dart';
import 'package:pomocnik_wokalisty/injection_container.dart' as di;
import 'package:pomocnik_wokalisty/l10n/app_localizations_delegates.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/recording_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';
import 'package:pomocnik_wokalisty/services/recording_foreground_service.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';
import 'package:pomocnik_wokalisty/socket_connection/services/network_monitor.dart';
import 'package:pomocnik_wokalisty/webscraping/models/search_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';
import 'package:pomocnik_wokalisty/webscraping/sources/tekstowo_service.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class FlowHarness {
  FlowHarness._();

  static late Directory _files;
  static late Directory _recordings;

  /// Answers the app's file dialogs - set [FakeFilePicker.nextPick] before
  /// a pick.
  static final picker = FakeFilePicker();

  /// A picked audio file with a path, like the picker's cached copy.
  static late File pickedAudio;

  /// Call once per file, in `setUpAll`. [onDevice] keeps the real platform
  /// plugins; otherwise they are faked for a widget test.
  static Future<void> setUpAll({required bool onDevice}) async {
    Hive.registerAdapters();
    await Hive.openBox<Song>(DataCollections.songsKey, bytes: Uint8List(0));
    await Hive.openBox<Playlist>(
      DataCollections.playlistsKey,
      bytes: Uint8List(0),
    );
    await Hive.openBox<Recording>(
      DataCollections.recordingsKey,
      bytes: Uint8List(0),
    );

    // In memory on a device too - the app's stored settings stay as they
    // are.
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
    await di.init();
    di.sl.allowReassignment = true;

    _files = await Directory.systemTemp.createTemp('app_flows');
    _recordings = Directory('${_files.path}/recordings');
    pickedAudio = File('${_files.path}/picker/test-tone.wav');
    await pickedAudio.create(recursive: true);
    await pickedAudio.writeAsBytes([1, 2, 3]);
    FilePickerPlatform.instance = picker;
    di.sl.registerSingleton<AudioFileStorage>(
      AudioFileStorage(
        directory: () async => Directory('${_files.path}/audio'),
      ),
    );
    di.sl.registerSingleton<RecordingService>(
      RecordingService(
        recordingsRepository: di.sl(),
        recorderFactory: _FakeRecorder.new,
        recordingsDirectory: () async => _recordings,
        durationReader: (_) async => 3000,
        foregroundService: const _NoForegroundService(),
      ),
    );
    di.sl.registerSingleton<InterstitialAdService>(_NoAdsService());
    di.sl.registerSingleton<TekstowoService>(FakeTekstowoService());

    if (onDevice) {
      await FullScreenHelper.init();
      WakelockHelper.init();
    } else {
      di.sl.registerSingleton<NetworkMonitor>(_FakeNetworkMonitor());
      final fullScreen = _FullScreenHelperMock();
      when(() => fullScreen.setFullScreen(any())).thenReturn(null);
      FullScreenHelper.instance = fullScreen;
      WakelockHelper.instance = _WakelockHelperMock();
      // The lyrics search checks the connection first.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/connectivity'),
            (call) async => call.method == 'check' ? ['wifi'] : null,
          );
    }
  }

  static Future<void> tearDownAll() async {
    await Hive.close();
    await _files.delete(recursive: true);
  }

  /// An empty library and default settings - every flow starts from here.
  static Future<void> reset() async {
    await Hive.box<Song>(DataCollections.songsKey).clear();
    await Hive.box<Playlist>(DataCollections.playlistsKey).clear();
    await Hive.box<Recording>(DataCollections.recordingsKey).clear();
    await LocalStorage.instance.clear();
    picker
      ..nextPick = null
      ..saved = null;
  }

  static SongsRepository get songs => di.sl();
  static PlaylistsRepository get playlists => di.sl();
  static RecordingsRepository get recordings => di.sl();

  /// Stores songs with the given titles (the author is "Author <title>")
  /// and returns them. Call it inside the test - no timers, they would not
  /// run in a widget test's fake time.
  static Future<List<Song>> addSongs(List<String> titles) async {
    final added = <Song>[];
    for (final title in titles) {
      final song = Song(
        uuid: const Uuid().v8(),
        title: title,
        author: 'Author $title',
        text: 'Lyrics of $title',
      );
      await songs.addSong(song);
      added.add(song);
    }
    return added;
  }

  /// Starts the app on the song list, in English, on a phone-sized screen.
  static Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppDependencies(
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routerConfig: createAppRouter(initialLocation: AppRoutes.home),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

/// The system file dialogs: a pick returns [nextPick], a save keeps the
/// bytes in [saved].
class FakeFilePicker extends FilePickerPlatform {
  PlatformFile? nextPick;
  Uint8List? saved;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => nextPick;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    String? dialogTitle,
    String? initialDirectory,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileSaving,
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    saved = bytes;
    return Uri.file('/saved/$fileName');
  }

  @override
  Future<void> clearTemporaryFiles() async {}
}

/// A file from the picker - with a [filePath], or without one like an
/// Android `content://` document.
final class FakePickedFile extends PlatformFile {
  FakePickedFile(this.name, List<int> bytes, {this.filePath})
    : bytes = Uint8List.fromList(bytes);

  @override
  final String name;
  final Uint8List bytes;
  final String? filePath;

  @override
  Uri get uri => filePath == null
      ? Uri.parse('content://com.example.documents/$name')
      : Uri.file(filePath!);

  @override
  get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

/// Search results for any query, and a text for any picked song.
class FakeTekstowoService extends TekstowoService {
  static const foundText = 'Found lyrics\nsecond line';

  SearchResultModel _songs(SongToFindModel song) =>
      SearchResultModel(song: song, state: ResultState.songsToChooseFinded)
        ..songsToChoose = [
          FindedSongModel(
            fullName: 'Kult - Arahja',
            title: 'Arahja',
            artist: 'Kult',
            link: 'piosenka,kult,arahja.html',
          ),
          FindedSongModel(
            fullName: 'Kult - Polska',
            title: 'Polska',
            artist: 'Kult',
            link: 'piosenka,kult,polska.html',
          ),
        ];

  @override
  Future<SearchResultModel> searchByArtistAndTitle(
    SongToFindModel songToFind,
    bool useLinkFromObject,
  ) async => _songs(songToFind);

  @override
  Future<SearchResultModel> searchByArtist(SongToFindModel songToFind) async =>
      _songs(songToFind);

  @override
  Future<SearchResultModel> searchByTitle(SongToFindModel songToFind) async =>
      _songs(songToFind);

  @override
  Future<SearchResultModel> searchTextByLink(
    SongToFindModel songToFind,
    bool useLinkFromObject,
  ) async =>
      SearchResultModel(song: songToFind, state: ResultState.textFinded)
        ..text = foundText;
}

/// Writes an empty file instead of recording the microphone.
class _FakeRecorder extends Fake implements AudioRecorder {
  String? _path;

  @override
  Future<bool> hasPermission({bool request = true}) async => true;

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    _path = path;
    await File(path).writeAsBytes(const []);
  }

  @override
  Future<String?> stop() async => _path;

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}
}

class _NoForegroundService extends RecordingForegroundService {
  const _NoForegroundService();

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}
}

class _NoAdsService extends Fake implements InterstitialAdService {
  int opportunities = 0;

  @override
  Future<void> preload() async {}

  @override
  void maybeShow() => opportunities++;

  @override
  void dispose() {}
}

class _FakeNetworkMonitor implements NetworkMonitor {
  @override
  Stream<void> get changes => const Stream.empty();
}

class _FullScreenHelperMock extends Mock implements FullScreenHelper {}

class _WakelockHelperMock extends Mock implements WakelockHelper {}
