import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations_en.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/bloc/add_playlist_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/helpers/playlist_edit_validator.dart';
import 'package:pomocnik_wokalisty/modules/playlists/models/playlist_model.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/song_validator.dart';

class _SongForm with SongValidator {}

class _PlaylistForm with PlaylistEditValidator {}

class MockPlaylistsRepository extends Mock implements PlaylistsRepository {}

void main() {
  final loc = AppLocalizationsEn();
  final form = _SongForm();

  test('blank song fields are rejected', () {
    expect(form.validateAuthor('   ', loc), loc.authorIsRequired);
    expect(form.validateText(' \n ', loc), loc.textIsRequired);
    expect(
      form.validateTitle('  ', loc, isTitleTaken: (_) => false),
      loc.titleIsRequired,
    );
  });

  test('a taken title is rejected', () {
    expect(
      form.validateTitle('Song', loc, isTitleTaken: (_) => true),
      loc.thereIsAlreadySongWithThisTitle,
    );
    expect(form.validateTitle('Song', loc, isTitleTaken: (_) => false), isNull);
  });

  test('a blank playlist name is rejected', () {
    expect(
      _PlaylistForm().validateName(' ', loc, isNameTaken: (_) => false),
      loc.nameIsRequired,
    );
  });

  test('adding a playlist checks the name against existing ones', () async {
    final repository = MockPlaylistsRepository();
    when(
      () => repository.getAllPlaylists(),
    ).thenReturn([const Playlist(uuid: 'p', name: 'Rock', songsIds: [])]);
    final bloc = AddPlaylistBloc(playlistsRepository: repository);
    addTearDown(bloc.close);

    expect(bloc.isNameTaken(' rock'), isTrue);
    expect(bloc.isNameTaken('Jazz'), isFalse);
  });
}
