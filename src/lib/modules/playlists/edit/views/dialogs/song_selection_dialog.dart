import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/search_field.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/bloc/songs_list_component_bloc.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/sort_menu.dart';

class SongSelectionDialog extends StatelessWidget {
  const SongSelectionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    // The song list of the app - the sort chosen here is its sort too.
    final songsList = context.read<SongsListComponentBloc>();
    return BlocProvider(
      create: (context) =>
          SongsListComponentBloc(
              songsRepository: context.read(),
              songDeletionService: context.read(),
              prefs: context.read(),
            )
            ..add(LoadSongsEvent())
            ..add(ChooseSongChangeEvent(value: true)),
      child: BlocListener<SongsListComponentBloc, SongsListComponentState>(
        listenWhen: (previous, current) =>
            previous.sortOption != current.sortOption,
        listener: (_, state) =>
            songsList.add(ChangeSortEvent(state.sortOption)),
        child: BlocBuilder<SongsListComponentBloc, SongsListComponentState>(
          builder: (context, state) {
            // The space left by the keyboard - in landscape a fixed share of
            // the screen did not fit above it.
            final available =
                MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom;
            // In landscape with the keyboard open only a few lines fit - the
            // title gives way to the search results.
            final compact = available < 400;
            return AlertDialog(
              // Scrolls instead of overflowing when even the minimum
              // height does not fit.
              scrollable: true,
              title: compact ? null : Text(localizations.songSelection),
              contentPadding: EdgeInsets.only(top: compact ? 8 : 20),
              insetPadding: compact
                  ? const EdgeInsets.symmetric(horizontal: 40, vertical: 8)
                  : null,
              actionsPadding: compact
                  ? const EdgeInsets.fromLTRB(24, 0, 24, 4)
                  : null,
              content: SizedBox(
                width: double.maxFinite,
                height: (available * (compact ? 0.6 : 0.5)).clamp(
                  compact ? 100.0 : 160.0,
                  600.0,
                ),
                child: Column(
                  children: [
                    SearchField(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      onChanged: (value) => context
                          .read<SongsListComponentBloc>()
                          .add(SearchSongsEvent(value)),
                      trailing: const SortMenu(),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: state.status == SongsListStatus.loading
                          ? const Center(child: CircularProgressIndicator())
                          : state.data.isEmpty
                          ? Center(
                              child: Text(
                                state.searchQuery.trim().isEmpty
                                    ? localizations.noSongs
                                    : localizations.noSearchResults,
                              ),
                            )
                          : ListView.separated(
                              itemCount: state.data.length,
                              separatorBuilder: (context, index) =>
                                  const Divider(),
                              itemBuilder: (context, index) {
                                final song = state.data[index];
                                final songAuthor = song.author.isEmpty
                                    ? "-"
                                    : song.author;
                                final songTitle = song.title.isEmpty
                                    ? "-"
                                    : song.title;

                                return CheckboxListTile(
                                  value: state.selectedSongs.contains(
                                    song.uuid,
                                  ),
                                  onChanged: (newValue) {
                                    if (newValue == true) {
                                      context
                                          .read<SongsListComponentBloc>()
                                          .add(SelectSongEvent(song: song));
                                    } else {
                                      context
                                          .read<SongsListComponentBloc>()
                                          .add(UnselectSongEvent(song: song));
                                    }
                                  },
                                  title: Text(
                                    songTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                        ),
                                  ),
                                  subtitle: Text(songAuthor),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(localizations.cancel),
                ),
                TextButton(
                  onPressed: state.selectedSongs.isEmpty
                      ? null
                      : () {
                          Navigator.of(context).pop(state.selectedSongs);
                        },
                  child: Text(localizations.confirm),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
