import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/ad_banner.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/bloc_text_form_field.dart';
import 'package:pomocnik_wokalisty/helpers/not_found_screen.dart';
import 'package:pomocnik_wokalisty/helpers/readable_width.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/cubit/playlist_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/helpers/playlist_edit_validator.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/partials/playlist_songs_list_component.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/views/dialogs/song_selection_dialog.dart';
import 'package:pomocnik_wokalisty/modules/presentation/bloc/presentation_bloc.dart';

class PlaylistEdit extends StatefulWidget {
  const PlaylistEdit({super.key, required this.playlistId});

  final String playlistId;

  @override
  State<PlaylistEdit> createState() => _PlaylistEditState();
}

class _PlaylistEditState extends State<PlaylistEdit>
    with PlaylistEditValidator {
  final _formKey = GlobalKey<FormState>();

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
    final localizations = AppLocalizations.of(context)!;

    return BlocProvider(
      create: (context) =>
          PlaylistEditCubit(playlistsRepository: context.read())
            ..initForm(widget.playlistId),
      child: BlocBuilder<PlaylistEditCubit, PlaylistEditState>(
        // Fields and the audio section rebuild themselves - the screen only
        // when the edited item or the validation mode changes, not on every
        // typed letter.
        buildWhen: (previous, current) =>
            previous.uuid != current.uuid ||
            previous.autovalidateMode != current.autovalidateMode,
        builder: (context, state) {
          final cubit = context.read<PlaylistEditCubit>();
          if (state.uuid.isEmpty) {
            return NotFoundScreen(message: localizations.playlistNotFound);
          }
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (bool didPop, dynamic result) async {
              if (didPop) return;

              if (!cubit.isModified) {
                Navigator.of(context).pop();
                return;
              }

              final action = await UIHelper.showExitConfirmationDialog(context);

              if (action == ExitAction.cancel) return;

              if (context.mounted) {
                if (action == ExitAction.saveAndExit) {
                  // Never save an invalid form - show the errors instead.
                  if (!_formKey.currentState!.validate()) {
                    cubit.updateAutovalidateMode(AutovalidateMode.always);
                    return;
                  }
                  if (!await UIHelper.runGuarded(context, cubit.save)) return;
                }
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.maybePop(context),
                ),
                title: Text(
                  localizations.editPlaylist,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              body: ReadableWidth(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // One scroll view for the form and the songs - dragging a
                    // song to a position off the screen scrolls it.
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            sliver: SliverMainAxisGroup(
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Column(
                                    children: [
                                      IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () =>
                                                    _showSongSelectionDialog(
                                                      context,
                                                      cubit,
                                                    ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Theme.of(
                                                    context,
                                                  ).scaffoldBackgroundColor,
                                                  foregroundColor: Theme.of(
                                                    context,
                                                  ).colorScheme.onSurface,
                                                  elevation: 0,
                                                  shape:
                                                      const RoundedRectangleBorder(),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 12,
                                                      ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(
                                                      Icons.queue_music,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    FittedBox(
                                                      child: Text(
                                                        localizations.addSong,
                                                        style: Theme.of(
                                                          context,
                                                        ).textTheme.labelMedium,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () =>
                                                    _runPresentationForSelected(
                                                      context,
                                                      cubit,
                                                    ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Theme.of(
                                                    context,
                                                  ).scaffoldBackgroundColor,
                                                  foregroundColor: Theme.of(
                                                    context,
                                                  ).colorScheme.onSurface,
                                                  elevation: 0,
                                                  shape:
                                                      const RoundedRectangleBorder(),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 12,
                                                      ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const ImageIcon(
                                                      AssetImage(
                                                        'assets/images/icons/presentation.png',
                                                      ),
                                                      size: 18,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    FittedBox(
                                                      child: Text(
                                                        localizations
                                                            .presentationScreen,
                                                        style: Theme.of(
                                                          context,
                                                        ).textTheme.labelMedium,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () {
                                                  if (_formKey.currentState!
                                                      .validate()) {
                                                    _savePlaylist(
                                                      context,
                                                      cubit,
                                                    );
                                                  } else {
                                                    cubit
                                                        .updateAutovalidateMode(
                                                          AutovalidateMode
                                                              .always,
                                                        );
                                                  }
                                                },
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Theme.of(
                                                    context,
                                                  ).scaffoldBackgroundColor,
                                                  foregroundColor: Theme.of(
                                                    context,
                                                  ).colorScheme.onSurface,
                                                  elevation: 0,
                                                  shape:
                                                      const RoundedRectangleBorder(),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 12,
                                                      ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(Icons.save),
                                                    const SizedBox(height: 4),
                                                    FittedBox(
                                                      child: Text(
                                                        localizations.save,
                                                        style: Theme.of(
                                                          context,
                                                        ).textTheme.labelMedium,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () => _confirmDelete(
                                                  context,
                                                  cubit,
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: Theme.of(
                                                    context,
                                                  ).scaffoldBackgroundColor,
                                                  foregroundColor: Theme.of(
                                                    context,
                                                  ).colorScheme.error,
                                                  elevation: 0,
                                                  shape:
                                                      const RoundedRectangleBorder(),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 12,
                                                      ),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    const Icon(Icons.delete),
                                                    const SizedBox(height: 4),
                                                    FittedBox(
                                                      child: Text(
                                                        localizations.delete,
                                                        style: Theme.of(
                                                          context,
                                                        ).textTheme.labelMedium,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16.0),
                                      Form(
                                        key: _formKey,
                                        autovalidateMode:
                                            state.autovalidateMode,
                                        child: Column(
                                          children: [
                                            BlocTextFormField<
                                              PlaylistEditCubit,
                                              PlaylistEditState
                                            >(
                                              bloc: cubit,
                                              selector: (state) => state.name,
                                              validator: (value) =>
                                                  validateName(
                                                    value,
                                                    localizations,
                                                    isNameTaken:
                                                        cubit.isNameTaken,
                                                  ),
                                              onChanged: cubit.updateName,
                                              textInputAction:
                                                  TextInputAction.done,
                                              onFieldSubmitted: (_) {
                                                if (_formKey.currentState!
                                                    .validate()) {
                                                  _savePlaylist(context, cubit);
                                                } else {
                                                  cubit.updateAutovalidateMode(
                                                    AutovalidateMode.always,
                                                  );
                                                }
                                              },
                                              decoration: InputDecoration(
                                                labelText: localizations.name,
                                                border:
                                                    const OutlineInputBorder(),
                                              ),
                                            ),
                                            const SizedBox(height: 8.0),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8.0),
                                    ],
                                  ),
                                ),
                                PlaylistSongsListComponent(
                                  playlistEditCubit: cubit,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const AdBanner(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _confirmDelete(BuildContext context, PlaylistEditCubit cubit) async {
    final localizations = AppLocalizations.of(context)!;
    final confirmed = await UIHelper.showConfirmDialog(
      context: context,
      title: localizations.confirmDeletion,
      content: localizations.areYouSureYouWantToDeleteThisPlaylist,
      confirmLabel: localizations.delete,
    );

    if (confirmed == true && context.mounted) {
      final deleted = await UIHelper.runGuarded(
        context,
        cubit.delete,
        kind: GuardedAction.delete,
      );
      if (deleted && context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _savePlaylist(
    BuildContext context,
    PlaylistEditCubit playlistEditCubit,
  ) async {
    if (!await UIHelper.runGuarded(context, playlistEditCubit.save)) return;

    if (context.mounted) {
      UIHelper.showSuccessSnackBar(
        context,
        AppLocalizations.of(context)!.savedSuccessfully,
      );
    }
  }

  void _runPresentationForSelected(
    BuildContext parentContext,
    PlaylistEditCubit cubit,
  ) async {
    final localizations = AppLocalizations.of(parentContext)!;

    if (cubit.isModified) {
      final shouldSave = await UIHelper.showSaveBeforeActionDialog(
        parentContext,
        content: localizations.unsavedChangesInPlaylist,
      );
      if (shouldSave == true) {
        if (!_formKey.currentState!.validate()) {
          cubit.updateAutovalidateMode(AutovalidateMode.always);
          return;
        }
        if (!mounted) return;
        if (!await UIHelper.runGuarded(context, cubit.save)) return;
      } else {
        return;
      }
    }

    if (!parentContext.mounted) return;

    final selectedSongs = cubit.state.songsIds;

    if (selectedSongs.isEmpty) {
      if (parentContext.mounted) {
        await UIHelper.showConfirmDialog(
          context: parentContext,
          title: localizations.noSongsAssigned,
          content: localizations.thePlaylistDoesNotContainAnySongs,
        );
      }
      return;
    }

    if (!parentContext.mounted) return;

    // The form is saved at this point - present its songs in their order.
    parentContext.read<PresentationBloc>().add(
      SongIdsPresentation(songIds: selectedSongs),
    );

    if (parentContext.mounted) {
      parentContext.push(AppRoutes.presentation);
    }
  }

  Future<void> _showSongSelectionDialog(
    BuildContext context,
    PlaylistEditCubit cubit,
  ) async {
    final selectedSongsIds = await showDialog<List<String>>(
      context: context,
      builder: (context) => const SongSelectionDialog(),
    );

    if (selectedSongsIds != null && selectedSongsIds.isNotEmpty) {
      cubit.addSongs(selectedSongsIds);
    }
  }
}
