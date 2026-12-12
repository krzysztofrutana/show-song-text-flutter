import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/connection_helper.dart';
import 'package:pomocnik_wokalisty/helpers/name_compare.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/song_validator.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/songs_ui_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/models/song_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/repositories/songs_repository.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/cubit/song_search_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/models/search_dialog_result_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/views/dialogs/search_dialog.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/bloc/songs_list_component_bloc.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/list/partials/list/songs_list_component.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';
import 'package:uuid/uuid.dart';

class SongsList extends StatefulWidget {
  const SongsList({super.key});

  @override
  State<SongsList> createState() => _SongsListState();
}

class _SongsListState extends State<SongsList> with SongValidator {
  final _quickSearchFormKey = GlobalKey<FormState>();
  bool _isAtEnd = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SongsListComponent(
        onAddPressed: () => _redirectToSongsAdd(context),
        onQuickSearchPressed: () => _showQuickAddModal(context),
        onIsAtEndChanged: (isAtEnd) => setState(() => _isAtEnd = isAtEnd),
      ),
      floatingActionButton:
          BlocBuilder<SongsListComponentBloc, SongsListComponentState>(
            builder: (context, state) => Visibility(
              visible: state.chooseSongs == false && !_isAtEnd,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 10,
                children: [
                  FloatingActionButton(
                    heroTag: "quickSearch",
                    backgroundColor: AppColors.of(context).accent,
                    foregroundColor: AppColors.of(context).onAccent,
                    child: const Icon(Icons.manage_search, size: 30),
                    onPressed: () => _showQuickAddModal(context),
                  ),
                  Visibility(
                    visible: state.data.isNotEmpty,
                    child: FloatingActionButton(
                      heroTag: "add",
                      child: const Icon(Icons.add, size: 30),
                      onPressed: () => _redirectToSongsAdd(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
      bottomNavigationBar:
          BlocBuilder<SongsListComponentBloc, SongsListComponentState>(
            builder: (internalContext, state) {
              final localizations = AppLocalizations.of(context)!;
              const double iconSize = 18;

              return Visibility(
                visible: state.chooseSongs == true,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            internalContext.read<SongsListComponentBloc>().add(
                              ClearSelectedSongs(),
                            );

                            internalContext.read<SongsListComponentBloc>().add(
                              ChooseSongChangeEvent(value: false),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).scaffoldBackgroundColor,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onSurface,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: Column(
                            children: [
                              const Icon(Icons.cancel_outlined, size: iconSize),
                              const SizedBox(height: 5),
                              Text(
                                localizations.cancel,
                                style: Theme.of(context).textTheme.labelMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () =>
                              _showDeleteConfirmModal(internalContext),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).scaffoldBackgroundColor,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.error,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: Column(
                            children: [
                              const ImageIcon(
                                AssetImage('assets/images/icons/delete.png'),
                                size: iconSize,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                localizations.delete,
                                style: Theme.of(context).textTheme.labelMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            SongsUIHelper.showAddSongsToPlaylistModal(
                              context: context,
                              selectedSongsIds: internalContext
                                  .read<SongsListComponentBloc>()
                                  .state
                                  .selectedSongs,
                              onSuccess: () {
                                internalContext
                                    .read<SongsListComponentBloc>()
                                    .add(ClearSelectedSongs());
                                internalContext
                                    .read<SongsListComponentBloc>()
                                    .add(ChooseSongChangeEvent(value: false));
                              },
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).scaffoldBackgroundColor,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onSurface,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: Column(
                            children: [
                              const ImageIcon(
                                AssetImage('assets/images/icons/playlist.png'),
                                size: iconSize,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                localizations.addToPlaylistSentence,
                                style: Theme.of(context).textTheme.labelMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () =>
                              _runPresentationForSelected(internalContext),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).scaffoldBackgroundColor,
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.onSurface,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          child: Column(
                            children: [
                              const ImageIcon(
                                AssetImage(
                                  'assets/images/icons/presentation.png',
                                ),
                                size: iconSize,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                localizations.presentationScreen,
                                style: Theme.of(context).textTheme.labelMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }

  void _redirectToSongsAdd(BuildContext context) {
    context.push(AppRoutes.newSong);
  }

  Future<void> _showDeleteConfirmModal(BuildContext parentContext) async {
    final localizations = AppLocalizations.of(context)!;
    final selectedSongsLength = parentContext
        .read<SongsListComponentBloc>()
        .state
        .selectedSongs
        .length;

    if (selectedSongsLength == 0) {
      return SongsUIHelper.showNoSongsSelectedDialog(
        context,
        message: localizations.youMustMarkSongsToBeDeleted,
      );
    } else {
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(localizations.deletingSongs),
            content: SingleChildScrollView(
              child: ListBody(
                children: <Widget>[
                  Text(localizations.areYouSureYouWantDeleteSelectedSongs),
                  Text(localizations.numberOfSongs(selectedSongsLength)),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text(localizations.cancel),
                onPressed: () => Navigator.of(context).pop(),
              ),
              TextButton(
                child: Text(localizations.delete),
                onPressed: () async {
                  // A second tap while the dialog closes is ignored.
                  if (!ModalRoute.of(context)!.isCurrent) return;
                  final done = Completer<void>();
                  parentContext.read<SongsListComponentBloc>().add(
                    RemoveSelectedSongsEvent(done: done),
                  );
                  Navigator.of(context).pop();

                  final deleted = await UIHelper.runGuarded(
                    parentContext,
                    () => done.future,
                    kind: GuardedAction.delete,
                  );
                  if (deleted && parentContext.mounted) {
                    UIHelper.showSuccessSnackBar(
                      parentContext,
                      localizations.deletedSuccessfully,
                    );
                  }
                },
              ),
            ],
          );
        },
      );
    }
  }

  void _runPresentationForSelected(BuildContext parentContext) async {
    final selectedSongs = parentContext
        .read<SongsListComponentBloc>()
        .state
        .selectedSongs;

    if (selectedSongs.isEmpty) {
      return SongsUIHelper.showNoSongsSelectedDialog(
        context,
        message: AppLocalizations.of(context)!.toRunPresentationSelectSongs,
      );
    }
    parentContext.read<PresentationBloc>().add(
      SongIdsPresentation(songIds: selectedSongs),
    );

    parentContext.push(AppRoutes.presentation);
  }

  Future<void> _showQuickAddModal(BuildContext parentContext) async {
    final localizations = AppLocalizations.of(context)!;
    var newSong = Song(
      uuid: const Uuid().v8(),
      author: "",
      title: "",
      text: "",
    );
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(localizations.quickSearch),
              content: SingleChildScrollView(
                child: Form(
                  key: _quickSearchFormKey,
                  child: Column(
                    children: [
                      ListBody(
                        children: <Widget>[
                          TextFormField(
                            decoration: InputDecoration(
                              hintText: localizations.enterAuthor,
                              labelText: localizations.author,
                            ),
                            validator: (value) {
                              if (newSong.author.isEmpty &&
                                  newSong.title.isEmpty) {
                                return localizations
                                    .toSearchForTextYouNeedAtLeastTitleOrAuthor;
                              }
                              return null;
                            },
                            onChanged: (value) {
                              setState(() {
                                newSong = newSong.copyWith(author: value);
                              });
                              _quickSearchFormKey.currentState!.validate();
                            },
                          ),
                          TextFormField(
                            decoration: InputDecoration(
                              hintText: localizations.enterTitle,
                              labelText: localizations.title,
                            ),
                            validator: (value) {
                              if (newSong.author.isEmpty &&
                                  newSong.title.isEmpty) {
                                return localizations
                                    .toSearchForTextYouNeedAtLeastTitleOrAuthor;
                              }
                              return null;
                            },
                            onChanged: (value) {
                              setState(() {
                                newSong = newSong.copyWith(title: value);
                              });
                              _quickSearchFormKey.currentState!.validate();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text(localizations.cancel),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                TextButton(
                  child: Text(localizations.search),
                  onPressed: () {
                    if (_quickSearchFormKey.currentState!.validate()) {
                      _onSearchClick(parentContext, newSong);
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _onSearchClick(BuildContext builderContext, Song newSong) async {
    final localizations = AppLocalizations.of(builderContext)!;
    if (!await ConnectionHelper.checkIfDeviceIsConnectedToInternet()) {
      _showNotConnectedInfo(localizations);
      return;
    }

    if (newSong.author.isEmpty && newSong.title.isEmpty) {
      _showInvalidSearchData(localizations);
      return;
    }

    final songToFind = SongToFindModel(newSong.author, newSong.title);

    if (builderContext.mounted) {
      final searchResult = await showDialog<SearchDialogResultModel>(
        context: builderContext,
        builder: (_) {
          // A fresh search for every dialog.
          return BlocProvider(
            create: (_) =>
                SongSearchCubit(tekstowoService: builderContext.read()),
            child: SearchDialog(
              songToFind: songToFind,
              sourceView: SearchSourceViewEnum.songAddForm,
            ),
          );
        },
      );

      if (searchResult != null) {
        if (mounted) context.read<InterstitialAdService>().maybeShow();

        if (searchResult.author != null &&
            searchResult.author!.isNotEmpty &&
            newSong.author != searchResult.author) {
          newSong = newSong.copyWith(author: searchResult.author);
        }

        if (searchResult.title != null &&
            searchResult.title!.isNotEmpty &&
            newSong.title != searchResult.title) {
          newSong = newSong.copyWith(title: searchResult.title);
        }

        newSong = newSong.copyWith(text: searchResult.text);

        if (builderContext.mounted) {
          _quickSearchResultPreviewModal(builderContext, newSong);
        }
      }
    }
  }

  void _showNotConnectedInfo(AppLocalizations localizations) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(localizations.noActiveInternetConnection)),
    );
  }

  void _showInvalidSearchData(AppLocalizations localizations) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(localizations.toSearchForTextYouNeedAtLeastTitleOrAuthor),
      ),
    );
  }

  final _previewFormKey = GlobalKey<FormState>();

  Future<void> _quickSearchResultPreviewModal(
    BuildContext parentContext,
    Song newSong,
  ) async {
    final localizations = AppLocalizations.of(context)!;
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(localizations.quickSearch),
          content: SingleChildScrollView(
            child: Form(
              key: _previewFormKey,
              child: Column(
                children: [
                  ListBody(
                    children: <Widget>[
                      TextFormField(
                        initialValue: newSong.author,
                        decoration: InputDecoration(
                          labelText: localizations.author,
                        ),
                        // The same rules as the song form.
                        validator: (value) =>
                            validateAuthor(value, localizations),
                        onChanged: (value) =>
                            newSong = newSong.copyWith(author: value),
                      ),
                      TextFormField(
                        initialValue: newSong.title,
                        decoration: InputDecoration(
                          labelText: localizations.title,
                        ),
                        validator: (value) => validateTitle(
                          value,
                          localizations,
                          isTitleTaken: _isTitleTaken,
                        ),
                        onChanged: (value) =>
                            newSong = newSong.copyWith(title: value),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        initialValue: newSong.text,
                        minLines: 12,
                        maxLines: null,
                        decoration: InputDecoration(
                          labelText: localizations.text,
                          alignLabelWithHint: true,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            validateText(value, localizations),
                        onChanged: (value) =>
                            newSong = newSong.copyWith(text: value),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: Text(localizations.save),
              onPressed: () async {
                if (!_previewFormKey.currentState!.validate()) return;
                final navigator = Navigator.of(context);

                if (await _saveSong(newSong) == null) return;
                navigator.pop();
              },
            ),
            TextButton(
              child: Text(localizations.saveAndLunchPresentation),
              onPressed: () async {
                if (!_previewFormKey.currentState!.validate()) return;
                final presentationBloc = parentContext.read<PresentationBloc>();
                final dialogNavigator = Navigator.of(context);
                final router = GoRouter.of(parentContext);

                final saved = await _saveSong(newSong);
                if (saved == null) return;
                presentationBloc.add(SongsPresentation(songs: [saved]));

                dialogNavigator.pop();
                router.push(AppRoutes.presentation);
              },
            ),
          ],
        );
      },
    );
  }

  bool _isTitleTaken(String title) => context
      .read<SongsRepository>()
      .getAllSongs()
      .any((song) => isSameName(song.title, title));

  /// Saves the song found by the quick search, trimmed like in the song
  /// form. Returns the saved song, `null` when saving failed.
  Future<Song?> _saveSong(Song newSong) async {
    final song = newSong.copyWith(
      title: newSong.title.trim(),
      author: newSong.author.trim(),
    );
    final repository = context.read<SongsRepository>();
    final saved = await UIHelper.runGuarded(
      context,
      () => repository.addSong(song),
    );
    return saved ? song : null;
  }
}
