import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/repositories/playlists_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/playlistsList/models/playlist_include_song_model.dart';

class SongPlaylistsListComponent extends StatefulWidget {
  const SongPlaylistsListComponent({
    super.key,
    required this.songId,
    this.onAddToPlaylist,
  });
  final String songId;
  final VoidCallback? onAddToPlaylist;

  @override
  State<SongPlaylistsListComponent> createState() =>
      _SongPlaylistsListComponentState();
}

class _SongPlaylistsListComponentState
    extends State<SongPlaylistsListComponent> {
  // Created once - a new stream on every rebuild would resubscribe and
  // flash an empty list.
  late final Stream<List<PlaylistIncludeSongModel>> _playlists = context
      .read<PlaylistsRepository>()
      .watchBySongId(widget.songId);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PlaylistIncludeSongModel>>(
      stream: _playlists,
      builder: (context, snapshot) =>
          _buildList(context, snapshot.data ?? const []),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<PlaylistIncludeSongModel> playlists,
  ) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: AppLocalizations.of(
          context,
        )!.playlistsToWhichSongHasBeenAdded,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(0)),
      ),
      child: playlists.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.onAddToPlaylist,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    elevation: 0,
                    shape: const RoundedRectangleBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.playlist_add),
                      const SizedBox(height: 4),
                      Text(AppLocalizations.of(context)!.addToFirstPlaylist),
                    ],
                  ),
                ),
              ),
            )
          : Container(
              padding: const EdgeInsets.all(4),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: playlists.length,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final playlistModel = playlists[index];
                  return ListTile(
                    title: Text(playlistModel.playlist.name),
                    subtitle: Text(
                      AppLocalizations.of(
                        context,
                      )!.position(playlistModel.position + 1),
                    ),
                    titleTextStyle: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                    contentPadding: const EdgeInsets.only(),
                    trailing: IconButton(
                      tooltip: AppLocalizations.of(context)!.removeFromPlaylist,
                      onPressed: () {
                        _removeSongFromPlaylist(playlistModel, context);
                      },
                      color: Theme.of(context).colorScheme.error,
                      icon: const Icon(Icons.highlight_remove_outlined),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Future<void> _removeSongFromPlaylist(
    PlaylistIncludeSongModel playlistModel,
    BuildContext parentContext,
  ) async {
    final localizations = AppLocalizations.of(parentContext)!;
    return showDialog<void>(
      context: parentContext,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations.removingSongFromPlaylist),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  localizations
                      .areYouSureYouWantRemoveCurrentSongFromPlaylistAtPosition(
                        playlistModel.playlist.name,
                        playlistModel.position + 1,
                      ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(localizations.yes),
              onPressed: () {
                // A second tap while the dialog closes must not remove
                // another entry (or close the screen).
                if (!ModalRoute.of(context)!.isCurrent) return;
                Navigator.of(context).pop();
                final playlists = parentContext.read<PlaylistsRepository>();
                UIHelper.runGuarded(
                  parentContext,
                  () => playlists.removeSongAt(
                    playlistModel.playlist.uuid,
                    playlistModel.position,
                  ),
                  kind: GuardedAction.delete,
                );
              },
            ),
          ],
        );
      },
    );
  }
}
