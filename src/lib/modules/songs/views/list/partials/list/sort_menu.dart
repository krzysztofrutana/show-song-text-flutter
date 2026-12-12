import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/bloc/songs_list_component_bloc.dart';

class SortMenu extends StatelessWidget {
  const SortMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final labels = {
      SongsSortOption.latest: localizations.latest,
      SongsSortOption.oldest: localizations.oldest,
      SongsSortOption.artistAndTitle: localizations.byArtistAndTitle,
      SongsSortOption.title: localizations.byTitle,
    };
    return BlocBuilder<SongsListComponentBloc, SongsListComponentState>(
      builder: (context, state) {
        return PopupMenuButton<SongsSortOption>(
          tooltip: localizations.sortBy,
          icon: const Icon(Icons.sort),
          onSelected: (SongsSortOption result) {
            context.read<SongsListComponentBloc>().add(ChangeSortEvent(result));
          },
          itemBuilder: (BuildContext context) => [
            for (final MapEntry(key: option, value: label) in labels.entries)
              PopupMenuItem<SongsSortOption>(
                value: option,
                child: Row(
                  children: [
                    Icon(
                      Icons.check,
                      color: state.sortOption == option
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                    ),
                    const SizedBox(width: 8),
                    // Wraps a long label (Polish, a large system font)
                    // instead of overflowing the menu.
                    Flexible(child: Text(label)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
