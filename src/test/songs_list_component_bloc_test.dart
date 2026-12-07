import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/services/song_deletion_service.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/bloc/songs_list_component_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSongsRepository extends Mock implements SongsRepository {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockSongDeletionService extends Mock implements SongDeletionService {}

void main() {
  group('SongsListComponentBloc', () {
    late MockSongsRepository mockSongsRepository;
    late MockSharedPreferences mockSharedPreferences;
    late SongsListComponentBloc bloc;

    final testSong = const Song(
      uuid: '1',
      title: 'Test Title',
      author: 'Test Author',
      text: 'Test Text',
    );

    setUpAll(() {
      mockSharedPreferences = MockSharedPreferences();
      when(() => mockSharedPreferences.getInt(any())).thenReturn(null);
    });

    setUp(() {
      mockSongsRepository = MockSongsRepository();
      bloc = SongsListComponentBloc(
        songsRepository: mockSongsRepository,
        songDeletionService: MockSongDeletionService(),
        prefs: mockSharedPreferences,
      );
    });

    tearDown(() {
      bloc.close();
    });

    test('initial state is correct', () {
      expect(bloc.state.status, SongsListStatus.initial);
      expect(bloc.state.data, isEmpty);
      expect(bloc.state.selectedSongs, isEmpty);
    });

    blocTest<SongsListComponentBloc, SongsListComponentState>(
      'emits success status and songs when LoadSongsEvent is added',
      setUp: () {
        when(
          () => mockSongsRepository.watchAllSongs(),
        ).thenAnswer((_) => Stream.value([testSong]));
      },
      build: () => bloc,
      act: (bloc) => bloc.add(LoadSongsEvent()),
      expect: () => [
        const SongsListComponentState(
          status: SongsListStatus.loading,
          data: [],
          chooseSongs: false,
          selectedSongs: [],
        ),
        SongsListComponentState(
          status: SongsListStatus.success,
          data: [testSong],
          chooseSongs: false,
          selectedSongs: const [],
        ),
      ],
    );

    group('search', () {
      const zolw = Song(
        uuid: 'z',
        title: 'Żółw',
        author: 'Zespół',
        text: 'Idzie żółw przez las',
      );
      const beyonce = Song(
        uuid: 'b',
        title: 'Halo',
        author: 'Beyoncé',
        text: 'Remember those walls I built',
      );

      Future<List<Song>> search(String query) async {
        when(
          () => mockSongsRepository.watchAllSongs(),
        ).thenAnswer((_) => Stream.value([zolw, beyonce]));
        bloc.add(LoadSongsEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(SearchSongsEvent(query));
        await Future<void>.delayed(const Duration(milliseconds: 400));
        return bloc.state.data;
      }

      test('ignores Polish letters', () async {
        expect(await search('zolw'), [zolw]);
      });

      test('ignores other diacritics and letter case', () async {
        expect(await search('BEYONCE'), [beyonce]);
      });

      test('finds a song by its lyrics', () async {
        expect(await search('przez las'), [zolw]);
        expect(await search('walls'), [beyonce]);
      });

      test('a short query does not search the lyrics', () async {
        // "la" is in the lyrics of both, but in no title or author.
        expect(await search('la'), isEmpty);
      });
    });

    blocTest<SongsListComponentBloc, SongsListComponentState>(
      'filters songs when SearchSongsEvent is added',
      setUp: () {
        when(() => mockSongsRepository.watchAllSongs()).thenAnswer(
          (_) => Stream.value([
            testSong,
            const Song(uuid: '2', title: 'Other', author: 'Author', text: ''),
          ]),
        );
      },
      build: () => bloc,
      act: (bloc) async {
        bloc.add(LoadSongsEvent());
        await Future<void>.delayed(Duration.zero);
        bloc.add(SearchSongsEvent('Test'));
      },
      wait: const Duration(milliseconds: 400), // debounce
      skip: 2, // loading + loaded
      expect: () => [
        SongsListComponentState(
          status: SongsListStatus.success,
          searchQuery: 'Test',
          data: [testSong],
          chooseSongs: false,
          selectedSongs: const [],
        ),
      ],
    );

    blocTest<SongsListComponentBloc, SongsListComponentState>(
      'follows repository changes without a manual reload',
      setUp: () {
        when(() => mockSongsRepository.watchAllSongs()).thenAnswer(
          (_) => Stream.fromIterable([
            const [],
            [testSong],
          ]),
        );
      },
      build: () => bloc,
      act: (bloc) => bloc.add(LoadSongsEvent()),
      skip: 1, // loading
      expect: () => [
        const SongsListComponentState(
          status: SongsListStatus.success,
          data: [],
          chooseSongs: false,
          selectedSongs: [],
        ),
        SongsListComponentState(
          status: SongsListStatus.success,
          data: [testSong],
          chooseSongs: false,
          selectedSongs: const [],
        ),
      ],
    );

    blocTest<SongsListComponentBloc, SongsListComponentState>(
      'adds song to selected when SelectSongEvent is added',
      build: () => bloc,
      act: (bloc) => bloc.add(SelectSongEvent(song: testSong)),
      expect: () => [
        const SongsListComponentState(
          selectedSongs: ['1'],
          data: [],
          chooseSongs: false,
        ),
      ],
    );

    blocTest<SongsListComponentBloc, SongsListComponentState>(
      'removes song from selected when UnselectSongEvent is added',
      seed: () => const SongsListComponentState(
        selectedSongs: ['1'],
        data: [],
        chooseSongs: false,
      ),
      build: () => bloc,
      act: (bloc) => bloc.add(UnselectSongEvent(song: testSong)),
      expect: () => [
        const SongsListComponentState(
          selectedSongs: [],
          data: [],
          chooseSongs: false,
        ),
      ],
    );

    blocTest<SongsListComponentBloc, SongsListComponentState>(
      'clears selected songs when ClearSelectedSongs is added',
      seed: () => const SongsListComponentState(
        selectedSongs: ['1'],
        chooseSongs: true,
        data: [],
      ),
      build: () => bloc,
      act: (bloc) => bloc.add(ClearSelectedSongs()),
      expect: () => [
        const SongsListComponentState(
          selectedSongs: [],
          chooseSongs: false,
          data: [],
        ),
      ],
    );
  });
}
