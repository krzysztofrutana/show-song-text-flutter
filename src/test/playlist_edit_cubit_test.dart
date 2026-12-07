import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/cubit/playlist_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

void main() {
  late MockPlaylistsRepository repository;
  late PlaylistEditCubit cubit;

  const edited = Playlist(uuid: 'p1', name: 'Rock', songsIds: []);
  const other = Playlist(uuid: 'p2', name: 'Pop', songsIds: []);

  setUp(() {
    repository = MockPlaylistsRepository();
    when(() => repository.getPlaylist('p1')).thenReturn(edited);
    when(() => repository.getAllPlaylists()).thenReturn([edited, other]);
    cubit = PlaylistEditCubit(playlistsRepository: repository)..initForm('p1');
  });

  tearDown(() => cubit.close());

  test('isNameTaken is true for a name used by another playlist', () {
    expect(cubit.isNameTaken('Pop'), isTrue);
  });

  test('isNameTaken ignores the edited playlist itself', () {
    expect(cubit.isNameTaken('Rock'), isFalse);
  });

  test('isNameTaken ignores letter case and spaces', () {
    expect(cubit.isNameTaken(' pop '), isTrue);
    expect(cubit.isNameTaken('ROCK'), isFalse);
  });

  test('isNameTaken is false for a free name', () {
    expect(cubit.isNameTaken('Jazz'), isFalse);
  });
}
