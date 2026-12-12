import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/cubit/playlist_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/views/dialogs/song_selection_dialog.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';

class PlaylistSongsListComponent extends StatefulWidget {
  const PlaylistSongsListComponent({
    super.key,
    required this.playlistEditCubit,
  });

  final PlaylistEditCubit playlistEditCubit;

  @override
  State<PlaylistSongsListComponent> createState() =>
      _PlaylistSongsListComponentState();
}

class _PlaylistSongsListComponentState
    extends State<PlaylistSongsListComponent> {
  List<Song> songs = [];

  @override
  void initState() {
    super.initState();

    initSongsList();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return BlocListener<PlaylistEditCubit, PlaylistEditState>(
      bloc: widget.playlistEditCubit,
      listenWhen: (previous, current) => previous.songsIds != current.songsIds,
      listener: (context, state) {
        initSongsList();
      },
      // A sliver, so the songs scroll together with the form above them and
      // dragging a song past the edge of the screen scrolls the screen.
      child: SliverMainAxisGroup(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                localizations.songsAddedToPlaylist,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
          DecoratedSliver(
            decoration: BoxDecoration(
              border: Border.all(color: theme.colorScheme.outline),
            ),
            sliver: songs.isEmpty
                ? SliverToBoxAdapter(child: _buildEmpty(context))
                : SliverReorderableList(
                    itemCount: songs.length,
                    itemBuilder: _buildSong,
                    proxyDecorator: (child, index, animation) =>
                        Material(elevation: 4, child: child),
                    onReorderItem: (int oldIndex, int newIndex) {
                      setState(() {
                        final item = songs.removeAt(oldIndex);
                        songs.insert(newIndex, item);

                        final songsIds = songs.map((x) => x.uuid).toList();

                        widget.playlistEditCubit.updateSongs(songsIds);
                      });
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => _showSongSelectionDialog(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add),
            const SizedBox(height: 4),
            Text(
              localizations.noSongs,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSong(BuildContext context, int index) {
    final song = songs[index];
    return ReorderableDelayedDragStartListener(
      key: _entryKey(index),
      index: index,
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: ReorderableDragStartListener(
            index: index,
            child: const Icon(Icons.drag_indicator),
          ),
          title: Text("${index + 1}. ${song.title}"),
          subtitle: Text(song.author),
          titleTextStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
          contentPadding: const EdgeInsets.only(right: 4),
          trailing: IconButton(
            tooltip: AppLocalizations.of(context)!.removeFromPlaylist,
            onPressed: () => _removeSongFromPlaylist(song, index, context),
            color: Theme.of(context).colorScheme.error,
            icon: const Icon(Icons.highlight_remove_outlined, size: 20),
          ),
        ),
      ),
    );
  }

  /// A key that follows the entry when it is moved. A song may be on the
  /// playlist more than once, so its id is combined with its occurrence.
  Key _entryKey(int index) {
    final uuid = songs[index].uuid;
    var occurrence = 0;
    for (var i = 0; i < index; i++) {
      if (songs[i].uuid == uuid) occurrence++;
    }
    return ValueKey('$uuid#$occurrence');
  }

  void initSongsList() {
    setState(() {
      final allSongs = context.read<SongsRepository>().getAllSongs();

      songs = [];
      for (var songId in widget.playlistEditCubit.state.songsIds) {
        final song = allSongs.firstWhereOrNull((x) => x.uuid == songId);

        if (song != null) {
          songs.add(song);
        }
      }
    });
  }

  Future<void> _removeSongFromPlaylist(
    Song song,
    int index,
    BuildContext parentContext,
  ) async {
    showDialog<void>(
      context: parentContext,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.removingSongFromPlaylist),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                Text(
                  AppLocalizations.of(
                    context,
                  )!.areYouSureYouWantRemoveSongFromPlaylistAtPosition(
                    song.author,
                    song.title,
                  ),
                ),
                Text(
                  AppLocalizations.of(
                    context,
                  )!.changesWillBeImplementedAfterSavingTheForm,
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(AppLocalizations.of(context)!.cancel),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(AppLocalizations.of(context)!.yes),
              onPressed: () {
                // The dialog may get a second tap while it closes - it must
                // not remove the next song.
                if (!ModalRoute.of(context)!.isCurrent) return;
                setState(() {
                  songs.removeAt(index);

                  final songsIds = songs.map((x) => x.uuid).toList();

                  widget.playlistEditCubit.updateSongs(songsIds);
                });

                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showSongSelectionDialog(BuildContext context) async {
    final selectedSongsIds = await showDialog<List<String>>(
      context: context,
      builder: (context) => const SongSelectionDialog(),
    );

    if (selectedSongsIds != null && selectedSongsIds.isNotEmpty) {
      widget.playlistEditCubit.addSongs(selectedSongsIds);
    }
  }
}
