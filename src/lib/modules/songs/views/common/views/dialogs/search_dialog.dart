import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/dialogs/progress_dialog.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/cubit/song_search_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/models/search_dialog_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/search_result_model.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';

enum SearchSourceViewEnum { songEditForm, songAddForm }

class SearchDialog extends StatefulWidget {
  const SearchDialog({
    super.key,
    required this.songToFind,
    required this.sourceView,
  });

  final SongToFindModel songToFind;
  final SearchSourceViewEnum sourceView;

  @override
  State<SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<SearchDialog> {
  @override
  void initState() {
    super.initState();
    context.read<SongSearchCubit>().initSearch(widget.songToFind);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      initSearch(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return BlocBuilder<SongSearchCubit, SongSearchState>(
      builder: (context, state) => AlertDialog(
        title: Text(
          state.status != ResultState.textFinded
              ? localizations.searching
              : localizations.textFound,
        ),
        content: SingleChildScrollView(
          child: Column(
            children: [
              if (state.status == ResultState.searchStarted) ...[
                // Loading pages may take a few seconds on a slow network.
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
              ],
              Visibility(
                visible: state.status != ResultState.textFinded,
                child: Text(_getTextByStatus(state.status, localizations)),
              ),
              Visibility(
                visible: state.status == ResultState.textFinded,
                child: SingleChildScrollView(
                  child: Text(state.findedText ?? ''),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: Text(localizations.cancel),
          ),
          if (state.status == ResultState.connectionError ||
              state.status == ResultState.unexpectedError)
            TextButton(
              onPressed: () {
                context.read<SongSearchCubit>().initSearch(widget.songToFind);
                initSearch(context);
              },
              child: Text(localizations.tryAgain),
            ),
          BlocBuilder<SongSearchCubit, SongSearchState>(
            builder: (context, state) => Visibility(
              visible:
                  state.status == ResultState.textFinded &&
                  state.songsToChoose.isNotEmpty,
              child: TextButton(
                onPressed: () {
                  context.read<SongSearchCubit>().backToSongsList();
                  _showChooseDialog(context);
                },
                child: Text(localizations.backToList),
              ),
            ),
          ),
          BlocBuilder<SongSearchCubit, SongSearchState>(
            builder: (context, state) => Visibility(
              visible: state.status == ResultState.textFinded,
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).pop(
                    SearchDialogResultModel(
                      text: state.findedText,
                      author: state.choosenSong?.artist,
                      title: state.choosenSong?.title,
                    ),
                  );
                },
                child: Text(localizations.confirm),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getTextByStatus(ResultState status, AppLocalizations localizations) {
    switch (status) {
      case ResultState.toManyArtistOnList:
        return localizations.tooManyMatchingArtistsFoundPleaseSpecifyArtistName;
      case ResultState.cannotFindAnyArtists:
        return localizations.couldntFindMatchingArtist;
      case ResultState.cannotFindAnySongs:
        return localizations.couldntFindMatchingSong;
      case ResultState.cannotFindText:
        return localizations.couldNotFindTextForGivenParameters;
      case ResultState.connectionError:
        return localizations.thereWasProblemWithConnection;
      case ResultState.invalidRequestData:
        return localizations.parametersProvidedAreIncorrect;
      case ResultState.searchStarted:
        return localizations.searchInProgress;
      case ResultState.textFinded:
        return localizations.textFound;
      case ResultState.songsToChooseFinded:
      case ResultState.chooseSongFromList:
      case ResultState.artistsToChooseFinded:
        return localizations.songSelection;
      case ResultState.unexpectedError:
        return localizations.unexpectedSearchError;
    }
  }

  void initSearch(BuildContext context) {
    final cubit = context.read<SongSearchCubit>();
    final songToFind = cubit.state.song;
    // Normalized values are null for empty or whitespace-only input.
    final hasArtist = songToFind?.normalizedArtist != null;
    final hasTitle = songToFind?.normalizedTitle != null;

    if (hasArtist && hasTitle) {
      _getChooseDialog(context, cubit.searchSongByArtistAndTitle());
    } else if (hasArtist) {
      _getChooseDialog(context, cubit.searchByArtists());
    } else if (hasTitle) {
      _getChooseDialog(context, cubit.searchSongByTitle());
    } else {
      cubit.processError(
        SearchResultModel(
          song: songToFind ?? SongToFindModel(null, null),
          state: ResultState.invalidRequestData,
        ),
      );
    }
  }

  void _getChooseDialog(BuildContext parentContext, Future<bool> future) {
    future.then(
      (data) async => parentContext.mounted
          ? data == true
                ? _showChooseDialog(parentContext)
                : {}
          : {},
    );
  }

  Future<void> _showChooseDialog(BuildContext parentContext) async {
    final localizations = AppLocalizations.of(parentContext)!;
    final result = await showDialog<FindedSongModel>(
      context: parentContext,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: Text(localizations.selectSong),
          children: _getSongsLists(parentContext, context),
        );
      },
    );

    if (parentContext.mounted) {
      if (result == null) {
        final cubit = parentContext.read<SongSearchCubit>();
        if (cubit.state.findedText != null) {
          cubit.backToText();
        } else if (cubit.state.status == ResultState.chooseSongFromList) {
          Navigator.of(parentContext).pop();
        }
      }
    }
  }

  List<Widget> _getSongsLists(
    BuildContext parentContext,
    BuildContext dialogContext,
  ) {
    final result = <Widget>[];
    final searchCubitState = parentContext.read<SongSearchCubit>().state;

    for (var song in searchCubitState.songsToChoose) {
      result.add(
        SimpleDialogOption(
          child: Text(song.fullName),
          onPressed: () async {
            parentContext.read<SongSearchCubit>().setChoosenSong(song);
            Navigator.of(dialogContext).pop(song);
            if (!parentContext.mounted) return;
            await _getSearchByChoosenSongDialog(parentContext);
          },
        ),
      );
    }

    return result;
  }

  Future<void> _getSearchByChoosenSongDialog(BuildContext parentContext) async {
    final localizations = AppLocalizations.of(parentContext)!;
    final searchFuture = parentContext
        .read<SongSearchCubit>()
        .searchByChoosenSong();

    await showDialog<void>(
      context: parentContext,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return ProgressDialog(
          future: searchFuture,
          message: localizations.searchInProgress,
        );
      },
    );
  }
}
