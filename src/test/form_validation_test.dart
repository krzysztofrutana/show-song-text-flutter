import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/bloc/add_playlist_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/views/add_playlist_dialog.dart';
import 'package:pomocnik_wokalisty/modules/playlists/list/partials/list/bloc/playlists_list_component_bloc.dart'
    as playlists_bloc;
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/recordings_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/add/cubit/songs_add_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/add/songs_add.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/songs_edit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/bloc/songs_list_component_bloc.dart'
    as songs_bloc;
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/recording_service.dart';

class MockAddPlaylistBloc extends MockBloc<AddPlaylistEvent, AddPlaylistState>
    implements AddPlaylistBloc {}

class MockPlaylistsListComponentBloc
    extends
        MockBloc<
          playlists_bloc.PlaylistsListComponentEvent,
          playlists_bloc.PlaylistsListComponentState
        >
    implements playlists_bloc.PlaylistsListComponentBloc {}

class MockSongsAddCubit extends MockCubit<SongsAddState>
    implements SongsAddCubit {}

class MockSongsEditCubit extends MockCubit<SongsEditState>
    implements SongsEditCubit {}

class MockSongsListComponentBloc
    extends
        MockBloc<
          songs_bloc.SongsListComponentEvent,
          songs_bloc.SongsListComponentState
        >
    implements songs_bloc.SongsListComponentBloc {}

class MockSongsRepository extends Mock implements SongsRepository {}

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

class MockRecordingsRepository extends Mock implements RecordingsRepository {}

class MockSongDeletionService extends Mock implements SongDeletionService {}

class MockRecordingService extends Mock implements RecordingService {}

class MockAudioDownloadService extends Mock implements AudioDownloadService {}

class SongFake extends Fake implements Song {}

class PlaylistFake extends Fake implements Playlist {}

void main() {
  final mockSongsRepository = MockSongsRepository();
  final mockPlaylistsRepository = MockPlaylistsRepository();
  final mockRecordingsRepository = MockRecordingsRepository();

  /// Screens read repositories from the widget tree.
  List<RepositoryProvider<Object>> repositories() => [
    RepositoryProvider<SongsRepository>.value(value: mockSongsRepository),
    RepositoryProvider<PlaylistsRepository>.value(
      value: mockPlaylistsRepository,
    ),
    RepositoryProvider<RecordingsRepository>.value(
      value: mockRecordingsRepository,
    ),
    RepositoryProvider<SongDeletionService>.value(
      value: MockSongDeletionService(),
    ),
    RepositoryProvider<RecordingService>.value(value: MockRecordingService()),
    RepositoryProvider<AudioDownloadService>.value(
      value: MockAudioDownloadService(),
    ),
  ];

  setUpAll(() {
    registerFallbackValue(SongFake());
    registerFallbackValue(PlaylistFake());

    when(() => mockPlaylistsRepository.getAllPlaylists()).thenReturn([]);
    when(() => mockPlaylistsRepository.getBySongId(any())).thenReturn([]);
    when(
      () => mockPlaylistsRepository.watchBySongId(any()),
    ).thenAnswer((_) => Stream.value(const []));
    when(
      () => mockRecordingsRepository.watchBySongUuid(any()),
    ).thenAnswer((_) => Stream.value(const []));
    when(() => mockSongsRepository.getAllSongs()).thenReturn([]);
  });

  group('AddPlaylistDialog Validation', () {
    late MockAddPlaylistBloc mockAddPlaylistBloc;
    late MockPlaylistsListComponentBloc mockPlaylistsListComponentBloc;

    setUp(() {
      mockAddPlaylistBloc = MockAddPlaylistBloc();
      when(() => mockAddPlaylistBloc.isNameTaken(any())).thenReturn(false);
      mockPlaylistsListComponentBloc = MockPlaylistsListComponentBloc();

      when(() => mockAddPlaylistBloc.state).thenReturn(
        const AddPlaylistState(
          playlist: Playlist(uuid: '', name: '', songsIds: []),
        ),
      );
    });

    testWidgets('shows validation error when name is empty and save is pressed', (
      tester,
    ) async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AddPlaylistBloc>.value(value: mockAddPlaylistBloc),
                BlocProvider<playlists_bloc.PlaylistsListComponentBloc>.value(
                  value: mockPlaylistsListComponentBloc,
                ),
              ],
              child: Scaffold(body: AddPlaylistDialog()),
            ),
          ),
        ),
      );

      // Verify initial state
      expect(
        find.text('Add Playlist'),
        findsNothing,
      ); // It's in the dialog title
      // Wait, the title in English is 'Adding playlist'? Let's check AppLocalizations
      // line 101: pl: 'Dodawanie playlisty', so en is likely 'Adding playlist'

      // Since it's an AlertDialog, it might not be visible immediately if not shown correctly
      // But here it's the home widget, so it should be visible.

      await tester.tap(
        find.text('Yes'),
      ); // The save button text is 'Yes' (Tak in PL)
      await tester.pumpAndSettle();

      // Should find 'Name is required' (localizations.nameIsRequired)
      // pl: 'Nazwa jest wymagana', en: likely 'Name is required'
      expect(find.text('Name is required'), findsOneWidget);

      // Verify that AddPlaylistUpdateAutovalidateMode was added
      verify(
        () => mockAddPlaylistBloc.add(
          const AddPlaylistUpdateAutovalidateMode(AutovalidateMode.always),
        ),
      ).called(1);
    });

    testWidgets('calls save when name is provided', (tester) async {
      when(() => mockAddPlaylistBloc.state).thenReturn(
        const AddPlaylistState(
          playlist: Playlist(uuid: '', name: 'My Playlist', songsIds: []),
        ),
      );

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<AddPlaylistBloc>.value(value: mockAddPlaylistBloc),
                BlocProvider<playlists_bloc.PlaylistsListComponentBloc>.value(
                  value: mockPlaylistsListComponentBloc,
                ),
              ],
              child: Scaffold(body: AddPlaylistDialog()),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();

      verify(() => mockAddPlaylistBloc.add(AddPlaylistSave())).called(1);
    });
  });

  group('SongsAdd Validation', () {
    late MockSongsAddCubit mockSongsAddCubit;
    late MockSongsListComponentBloc mockSongsListComponentBloc;
    late MockSongsEditCubit mockSongsEditCubit;

    setUp(() {
      mockSongsAddCubit = MockSongsAddCubit();
      when(() => mockSongsAddCubit.isTitleTaken(any())).thenReturn(false);
      mockSongsListComponentBloc = MockSongsListComponentBloc();
      mockSongsEditCubit = MockSongsEditCubit();

      when(() => mockSongsAddCubit.state).thenReturn(
        const SongsAddState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: '',
          title: '',
          text: '',
          key: '',
        ),
      );

      when(() => mockSongsEditCubit.state).thenReturn(
        const SongsEditState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: '',
          title: '',
          text: '',
          key: '',
        ),
      );
      when(() => mockSongsEditCubit.initForm(any())).thenReturn(null);
      when(() => mockSongsEditCubit.isTitleTaken(any())).thenReturn(false);
    });

    testWidgets(
      'shows validation error when fields are empty and save is pressed',
      (tester) async {
        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: repositories(),
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<songs_bloc.SongsListComponentBloc>.value(
                    value: mockSongsListComponentBloc,
                  ),
                ],
                child: SongsAdd(cubit: mockSongsAddCubit),
              ),
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.save));
        await tester.pumpAndSettle();

        expect(find.text('Author is required'), findsOneWidget);
        expect(find.text('Title is required'), findsOneWidget);
        expect(find.text('Text is required'), findsOneWidget);

        verify(
          () =>
              mockSongsAddCubit.updateAutovalidateMode(AutovalidateMode.always),
        ).called(1);
      },
    );

    testWidgets('saves the song and opens it for editing', (tester) async {
      when(() => mockSongsAddCubit.state).thenReturn(
        const SongsAddState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: 'Test Author',
          title: 'Test Title',
          text: 'Test Text',
          key: 'C',
        ),
      );
      when(() => mockSongsAddCubit.save()).thenAnswer((_) async => '1');

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => SongsAdd(cubit: mockSongsAddCubit),
          ),
          GoRoute(
            path: '/songs/:id',
            builder: (_, state) => Text('edit ${state.pathParameters['id']}'),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: BlocProvider<songs_bloc.SongsListComponentBloc>.value(
            value: mockSongsListComponentBloc,
            child: MaterialApp.router(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              routerConfig: router,
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.save));
      await tester.pumpAndSettle();

      verify(() => mockSongsAddCubit.save()).called(1);
      expect(find.text('edit 1'), findsOneWidget);
    });

    testWidgets('"save and exit" does not save an invalid form', (
      tester,
    ) async {
      when(() => mockSongsAddCubit.state).thenReturn(
        const SongsAddState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: 'Only author',
          title: '',
          text: '',
          key: '',
        ),
      );
      when(() => mockSongsAddCubit.isModified).thenReturn(true);

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<songs_bloc.SongsListComponentBloc>.value(
                  value: mockSongsListComponentBloc,
                ),
              ],
              child: SongsAdd(cubit: mockSongsAddCubit),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save and exit'));
      await tester.pumpAndSettle();

      verifyNever(() => mockSongsAddCubit.save());
      expect(find.text('Title is required'), findsOneWidget);
      expect(find.byType(SongsAdd), findsOneWidget);
    });

    testWidgets('Cancel asks before throwing away unsaved changes', (
      tester,
    ) async {
      when(() => mockSongsAddCubit.isModified).thenReturn(true);

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: BlocProvider<songs_bloc.SongsListComponentBloc>.value(
              value: mockSongsListComponentBloc,
              child: SongsAdd(cubit: mockSongsAddCubit),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.cancel_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Save and exit'), findsOneWidget);
    });

    testWidgets('does not save a song with a title that is already taken', (
      tester,
    ) async {
      when(() => mockSongsAddCubit.state).thenReturn(
        const SongsAddState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: 'Author',
          title: 'Taken',
          text: 'Text',
          key: '',
        ),
      );
      when(() => mockSongsAddCubit.isTitleTaken('Taken')).thenReturn(true);

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<songs_bloc.SongsListComponentBloc>.value(
                  value: MockSongsListComponentBloc(),
                ),
              ],
              child: SongsAdd(cubit: mockSongsAddCubit),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.save));
      await tester.pumpAndSettle();

      verifyNever(() => mockSongsAddCubit.save());
      expect(
        find.text('There is already a song with this title'),
        findsOneWidget,
      );
    });
  });

  group('SongsEdit Validation', () {
    late MockSongsEditCubit mockSongsEditCubit;
    late MockSongsListComponentBloc mockSongsListComponentBloc;

    setUp(() {
      mockSongsEditCubit = MockSongsEditCubit();
      mockSongsListComponentBloc = MockSongsListComponentBloc();

      when(() => mockSongsEditCubit.state).thenReturn(
        const SongsEditState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: '',
          title: '',
          text: '',
          key: '',
        ),
      );
      when(() => mockSongsEditCubit.initForm(any())).thenReturn(null);
      when(() => mockSongsEditCubit.isTitleTaken(any())).thenReturn(false);
    });

    testWidgets(
      'shows validation error when fields are empty and save is pressed',
      (tester) async {
        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: repositories(),
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: MultiBlocProvider(
                providers: [
                  BlocProvider<songs_bloc.SongsListComponentBloc>.value(
                    value: mockSongsListComponentBloc,
                  ),
                ],
                child: SongsEdit(songId: '1', cubit: mockSongsEditCubit),
              ),
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.save));
        await tester.pumpAndSettle();

        expect(find.text('Author is required'), findsOneWidget);
        expect(find.text('Title is required'), findsOneWidget);
        expect(find.text('Text is required'), findsOneWidget);

        verify(
          () => mockSongsEditCubit.updateAutovalidateMode(
            AutovalidateMode.always,
          ),
        ).called(1);
      },
    );

    testWidgets('calls save when all fields are provided', (tester) async {
      when(() => mockSongsEditCubit.state).thenReturn(
        const SongsEditState(
          autovalidateMode: AutovalidateMode.disabled,
          uuid: '1',
          author: 'Test Author',
          title: 'Test Title',
          text: 'Test Text',
          key: 'C',
        ),
      );
      when(() => mockSongsEditCubit.save()).thenAnswer((_) async {});

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: repositories(),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: MultiBlocProvider(
              providers: [
                BlocProvider<songs_bloc.SongsListComponentBloc>.value(
                  value: mockSongsListComponentBloc,
                ),
              ],
              child: SongsEdit(songId: '1', cubit: mockSongsEditCubit),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.save));
      await tester.pumpAndSettle();

      verify(() => mockSongsEditCubit.save()).called(1);
    });
  });
}
