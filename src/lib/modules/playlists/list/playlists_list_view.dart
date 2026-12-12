import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/bloc/add_playlist_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/views/add_playlist_dialog.dart';
import 'package:pomocnik_wokalisty/modules/playlists/list/partials/list/bloc/playlists_list_component_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/list/partials/list/playlists_list_component.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';

class PlaylistsList extends StatefulWidget {
  const PlaylistsList({super.key});

  @override
  State<PlaylistsList> createState() => _PlaylistsListState();
}

class _PlaylistsListState extends State<PlaylistsList> {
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
      body: PlaylistsListComponent(
        onAddPressed: () => _showCreatePlaylistModal(context),
        onIsAtEndChanged: (isAtEnd) => setState(() => _isAtEnd = isAtEnd),
      ),
      floatingActionButton: Visibility(
        visible: !_isAtEnd,
        child: FloatingActionButton(
          heroTag: "add",
          child: const Icon(Icons.add, size: 30),
          onPressed: () => _showCreatePlaylistModal(context),
        ),
      ),
      bottomNavigationBar:
          BlocBuilder<PlaylistsListComponentBloc, PlaylistsListComponentState>(
            builder: (internalContext, state) {
              final localizations = AppLocalizations.of(context)!;
              const double iconSize = 18;

              return Visibility(
                visible: state.choosePlaylists == true,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            internalContext
                                .read<PlaylistsListComponentBloc>()
                                .add(ClearSelectedPlaylists());

                            internalContext
                                .read<PlaylistsListComponentBloc>()
                                .add(ChoosePlaylistChangeEvent(value: false));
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

  Future<void> _showDeleteConfirmModal(BuildContext parentContext) async {
    final localizations = AppLocalizations.of(context)!;
    final selectedPlaylistsLength = parentContext
        .read<PlaylistsListComponentBloc>()
        .state
        .selectedPlaylists
        .length;

    if (selectedPlaylistsLength == 0) {
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(
              localizations.noPlaylistsSelected,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            content: SingleChildScrollView(
              child: ListBody(
                children: <Widget>[
                  Text(localizations.youShouldMarkThePlaylistsToBeDeleted),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text(localizations.ok),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      );
    } else {
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(localizations.deletingPlaylists),
            content: SingleChildScrollView(
              child: ListBody(
                children: <Widget>[
                  Text(localizations.areYouSureYouWantDeletSelectedLists),
                  Text(
                    localizations.numberOfPlaylists(selectedPlaylistsLength),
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
                child: Text(localizations.delete),
                onPressed: () async {
                  // A second tap while the dialog closes is ignored.
                  if (!ModalRoute.of(context)!.isCurrent) return;
                  final done = Completer<void>();
                  parentContext.read<PlaylistsListComponentBloc>().add(
                    RemoveSelectedPlaylistsEvent(done: done),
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

  Future<void> _showCreatePlaylistModal(BuildContext parentContext) async {
    final playlistId = await showDialog<String?>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return BlocProvider(
          create: (_) =>
              AddPlaylistBloc(playlistsRepository: parentContext.read()),
          child: AddPlaylistDialog(),
        );
      },
    );

    if (playlistId != null && parentContext.mounted) {
      parentContext.push(AppRoutes.playlist(playlistId));
    }
  }

  void _runPresentationForSelected(BuildContext parentContext) async {
    final localizations = AppLocalizations.of(parentContext)!;
    final selectedPlaylistsLength = parentContext
        .read<PlaylistsListComponentBloc>()
        .state
        .selectedPlaylists
        .length;

    if (selectedPlaylistsLength == 0) {
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(
              localizations.noPlaylistsSelected,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            content: SingleChildScrollView(
              child: ListBody(
                children: <Widget>[
                  Text(localizations.pleaseSelectPlaylistForPresentation),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text(localizations.ok),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      );
    } else if (selectedPlaylistsLength > 1) {
      return showDialog<void>(
        context: context,
        barrierDismissible: false, // user must tap button!
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text(
              localizations.presentationIsOnlyPossibleForOneList,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            content: SingleChildScrollView(
              child: ListBody(
                children: <Widget>[
                  Text(localizations.pleaseSelectOnlyOneListForPresentation),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                child: Text(localizations.ok),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          );
        },
      );
    } else {
      final listState = parentContext.read<PlaylistsListComponentBloc>().state;
      final playlist = listState.data.firstWhereOrNull(
        (playlist) => playlist.uuid == listState.selectedPlaylists.first,
      );

      if (playlist == null) {
        return showDialog<void>(
          context: context,
          barrierDismissible: false, // user must tap button!
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(
                localizations.error,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              content: SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Text(
                      localizations
                          .anErrorOccurredWhileRetrievingListInformation,
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: Text(localizations.ok),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            );
          },
        );
      }

      parentContext.read<PresentationBloc>().add(
        PlaylistPresentation(playlist: playlist),
      );

      parentContext.push(AppRoutes.presentation);
    }
  }
}
