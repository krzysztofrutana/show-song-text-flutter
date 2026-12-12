import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/ad_banner.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
import 'package:pomocnik_wokalisty/helpers/bloc_text_form_field.dart';
import 'package:pomocnik_wokalisty/helpers/connection_helper.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/not_found_screen.dart';
import 'package:pomocnik_wokalisty/helpers/readable_width.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';
import 'package:pomocnik_wokalisty/modules/recordings/widgets/recording_widgets.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/song_validator.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/songs_ui_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/cubit/song_search_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/models/search_dialog_result_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/views/dialogs/search_dialog.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/playlistsList/song_playlists_list_component.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/recordingsList/song_recordings_list_component.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';

class SongsEdit extends StatefulWidget {
  const SongsEdit({super.key, required this.songId, this.cubit});

  final String songId;
  final SongsEditCubit? cubit;

  @override
  State<SongsEdit> createState() => _SongsEditState();
}

class _SongsEditState extends State<SongsEdit> with SongValidator {
  final _formKey = GlobalKey<FormState>();
  late final RecordingCubit _recordingCubit;

  @override
  void initState() {
    super.initState();
    _recordingCubit = RecordingCubit(recordingService: context.read());
  }

  @override
  void dispose() {
    // Discards a recording that was not stopped.
    _recordingCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) {
            final cubit =
                widget.cubit ??
                SongsEditCubit(
                  songsRepository: context.read(),
                  songDeletionService: context.read(),
                  audioDownloadService: context.read(),
                  audioFileStorage: context.read(),
                );
            cubit.initForm(widget.songId);
            return cubit;
          },
        ),
        BlocProvider.value(value: _recordingCubit),
      ],
      child: BlocBuilder<SongsEditCubit, SongsEditState>(
        // Fields and the audio section rebuild themselves - the screen only
        // when the edited item or the validation mode changes, not on every
        // typed letter.
        buildWhen: (previous, current) =>
            previous.uuid != current.uuid ||
            previous.autovalidateMode != current.autovalidateMode,
        builder: (context, state) {
          final cubit = context.read<SongsEditCubit>();
          if (state.uuid.isEmpty) {
            return NotFoundScreen(message: localizations.songNotFound);
          }
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (bool didPop, dynamic result) async {
              if (didPop) return;

              if (!await confirmLeavingRecording(context, _recordingCubit)) {
                return;
              }
              if (!context.mounted) return;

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
            child: RecordingErrorListener(
              child: BlocListener<RecordingCubit, RecordingState>(
                // An ad may follow a finished take - recording in the
                // presentation never shows one.
                listenWhen: (previous, current) =>
                    previous.isRecording &&
                    !current.isRecording &&
                    !current.failed,
                listener: (context, _) =>
                    context.read<InterstitialAdService>().maybeShow(),
                child: Scaffold(
                  appBar: AppBar(
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    title: Text(
                      localizations.editSong,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  body: ReadableWidth(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                              child: Column(
                                children: [
                                  const RecordingProgressIndicator(
                                    padding: EdgeInsets.only(bottom: 8),
                                  ),
                                  IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () =>
                                                _onSearchClick(context, cubit),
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
                                              children: [
                                                const Icon(Icons.search),
                                                const SizedBox(height: 4),
                                                Text(
                                                  localizations.search,
                                                  textAlign: TextAlign.center,
                                                  overflow:
                                                      TextOverflow.visible,
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.labelMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () =>
                                                _showAddToPlaylistModal(
                                                  context,
                                                  cubit,
                                                  state.uuid,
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
                                              children: [
                                                const Icon(Icons.playlist_add),
                                                const SizedBox(height: 4),
                                                Text(
                                                  localizations
                                                      .addToPlaylistSentence,
                                                  textAlign: TextAlign.center,
                                                  overflow:
                                                      TextOverflow.visible,
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.labelMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: _RecordButton(
                                            songId: state.uuid,
                                          ),
                                        ),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () {
                                              if (_formKey.currentState!
                                                  .validate()) {
                                                _saveSong(context, cubit);
                                              } else {
                                                cubit.updateAutovalidateMode(
                                                  AutovalidateMode.always,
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
                                              children: [
                                                const Icon(Icons.save),
                                                const SizedBox(height: 4),
                                                Text(
                                                  localizations.save,
                                                  textAlign: TextAlign.center,
                                                  overflow:
                                                      TextOverflow.visible,
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.labelMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: ElevatedButton(
                                            onPressed: () =>
                                                _confirmDelete(context, cubit),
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
                                              children: [
                                                const Icon(Icons.delete),
                                                const SizedBox(height: 4),
                                                Text(
                                                  localizations.delete,
                                                  textAlign: TextAlign.center,
                                                  overflow:
                                                      TextOverflow.visible,
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.labelMedium,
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
                                    autovalidateMode: state.autovalidateMode,
                                    child: Column(
                                      children: [
                                        BlocTextFormField<
                                          SongsEditCubit,
                                          SongsEditState
                                        >(
                                          bloc: cubit,
                                          selector: (state) => state.author,
                                          validator: (value) => validateAuthor(
                                            value,
                                            localizations,
                                          ),
                                          onChanged: cubit.updateAuthor,
                                          textInputAction: TextInputAction.next,
                                          decoration: InputDecoration(
                                            labelText: localizations.author,
                                            border: const OutlineInputBorder(),
                                          ),
                                        ),
                                        const SizedBox(height: 8.0),
                                        BlocTextFormField<
                                          SongsEditCubit,
                                          SongsEditState
                                        >(
                                          bloc: cubit,
                                          selector: (state) => state.title,
                                          validator: (value) => validateTitle(
                                            value,
                                            localizations,
                                            isTitleTaken: cubit.isTitleTaken,
                                          ),
                                          onChanged: cubit.updateTitle,
                                          textInputAction: TextInputAction.next,
                                          decoration: InputDecoration(
                                            labelText: localizations.title,
                                            border: const OutlineInputBorder(),
                                          ),
                                        ),
                                        const SizedBox(height: 8.0),
                                        BlocTextFormField<
                                          SongsEditCubit,
                                          SongsEditState
                                        >(
                                          bloc: cubit,
                                          selector: (state) => state.text,
                                          validator: (value) => validateText(
                                            value,
                                            localizations,
                                          ),
                                          onChanged: cubit.updateText,
                                          minLines: 12,
                                          maxLines: null,
                                          textInputAction:
                                              TextInputAction.newline,
                                          decoration: InputDecoration(
                                            labelText: localizations.text,
                                            alignLabelWithHint: true,
                                            border: const OutlineInputBorder(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16.0),
                                  _buildAudioSection(cubit, localizations),
                                  const SizedBox(height: 8.0),
                                  SongPlaylistsListComponent(
                                    songId: widget.songId,
                                    onAddToPlaylist: () =>
                                        _showAddToPlaylistModal(
                                          context,
                                          cubit,
                                          state.uuid,
                                        ),
                                  ),
                                  const SizedBox(height: 8.0),
                                  SongRecordingsListComponent(
                                    songId: widget.songId,
                                  ),
                                  const SizedBox(height: 8.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const AdBanner(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAudioSection(SongsEditCubit cubit, AppLocalizations loc) {
    return BlocBuilder<SongsEditCubit, SongsEditState>(
      bloc: cubit,
      builder: (context, state) {
        final hasFile = state.audioFilePath != null;
        final hasUrl = state.audioUrl != null && state.audioUrl!.isNotEmpty;

        return InputDecorator(
          decoration: InputDecoration(
            labelText: loc.audioUrl,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
            contentPadding: const EdgeInsets.only(
              top: 20,
              left: 10,
              right: 10,
              bottom: 30,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: state.audioUrl ?? '',
                      enabled: !hasFile,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: loc.audioYouTubeHint,
                        border: const OutlineInputBorder(),
                      ),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (value) =>
                          value == null ||
                              value.trim().isEmpty ||
                              AudioUrlHelper.isPlayableLink(value)
                          ? null
                          : loc.audioLinkMustBeHttps,
                      onChanged: (value) =>
                          cubit.updateAudioUrl(value.isEmpty ? null : value),
                    ),
                  ),
                  if (hasUrl && !hasFile)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: state.isAudioCached
                          ? Icon(
                              Icons.check_circle,
                              color: AppColors.of(context).success,
                            )
                          : IconButton(
                              icon: state.isDownloadingAudio
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.download),
                              onPressed: state.isDownloadingAudio
                                  ? null
                                  : () => _downloadAudio(cubit, loc),
                              tooltip: loc.audioFile,
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      hasFile
                          ? loc.audioFileSelected(
                              state.audioFilePath!
                                  .split(Platform.pathSeparator)
                                  .last,
                            )
                          : loc.audioNoFile,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.folder_open),
                    onPressed: hasUrl ? null : () => _pickAudioFile(cubit),
                    tooltip: loc.audioFile,
                  ),
                  if (hasFile)
                    IconButton(
                      icon: Icon(
                        Icons.clear,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => cubit.updateAudioFilePath(null),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _downloadAudio(
    SongsEditCubit cubit,
    AppLocalizations loc,
  ) async {
    try {
      final success = await cubit.downloadAudio();
      if (mounted) {
        if (success) {
          UIHelper.showSuccessSnackBar(context, loc.audioDownloadedToCache);
          context.read<InterstitialAdService>().maybeShow();
        } else {
          UIHelper.showErrorSnackBar(context, loc.audioDownloadFailed);
        }
      }
    } on NotAudioException {
      if (mounted) {
        UIHelper.showErrorSnackBar(context, loc.audioLinkIsNotAudio);
      }
    } catch (error, stackTrace) {
      // Network or YouTube errors are not meaningful to the user.
      ErrorReporting.report(error, stackTrace);
      if (mounted) {
        UIHelper.showErrorSnackBar(context, loc.audioDownloadFailed);
      }
    }
  }

  Future<void> _pickAudioFile(SongsEditCubit cubit) async {
    final file = await FilePicker.pickFile(type: FileType.audio);
    if (file == null) return;

    // On Android the picker may return a content:// URI without a file path;
    // the presentation player supports both.
    cubit.updateAudioFilePath(file.path ?? file.uri.toString());
  }

  Future<void> _saveSong(
    BuildContext context,
    SongsEditCubit songAddCubit,
  ) async {
    if (!await UIHelper.runGuarded(context, songAddCubit.save)) return;

    if (context.mounted) {
      UIHelper.showSuccessSnackBar(
        context,
        AppLocalizations.of(context)!.savedSuccessfully,
      );
    }
  }

  void _confirmDelete(BuildContext context, SongsEditCubit cubit) async {
    final localizations = AppLocalizations.of(context)!;
    final confirmed = await UIHelper.showConfirmDialog(
      context: context,
      title: localizations.confirmDeletion,
      content: localizations.areYouSureYouWantToDeleteThisSong,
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

  Future<void> _onSearchClick(
    BuildContext builderContext,
    SongsEditCubit songEditCubit,
  ) async {
    final localizations = AppLocalizations.of(builderContext)!;

    if (!await ConnectionHelper.checkIfDeviceIsConnectedToInternet()) {
      if (builderContext.mounted) {
        _showNotConnectedInfo(builderContext, localizations);
      }
      return;
    }

    if (!builderContext.mounted) return;

    if (songEditCubit.state.author.isEmpty &&
        songEditCubit.state.title.isEmpty) {
      if (builderContext.mounted) {
        _showInvalidSearchData(builderContext, localizations);
      }
      return;
    }

    final songToFind = SongToFindModel(
      songEditCubit.state.author,
      songEditCubit.state.title,
    );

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
        if (!builderContext.mounted ||
            !await SongsUIHelper.confirmReplaceWithFound(
              builderContext,
              currentText: songEditCubit.state.text,
            )) {
          return;
        }
        songEditCubit.updateText(searchResult.text);

        if (searchResult.author != null &&
            searchResult.author!.isNotEmpty &&
            searchResult.author != songEditCubit.state.author) {
          songEditCubit.updateAuthor(searchResult.author);
        }

        if (searchResult.title != null &&
            searchResult.title!.isNotEmpty &&
            searchResult.title != songEditCubit.state.title) {
          songEditCubit.updateTitle(searchResult.title);
        }
      }
    }
  }

  void _showNotConnectedInfo(
    BuildContext context,
    AppLocalizations localizations,
  ) {
    UIHelper.showErrorSnackBar(
      context,
      localizations.noActiveInternetConnection,
    );
  }

  void _showInvalidSearchData(
    BuildContext context,
    AppLocalizations localizations,
  ) {
    UIHelper.showErrorSnackBar(
      context,
      localizations.toSearchForTextYouNeedAtLeastTitleOrAuthor,
    );
  }

  Future<void> _showAddToPlaylistModal(
    BuildContext context,
    SongsEditCubit cubit,
    String songId,
  ) async {
    if (cubit.isModified) {
      final shouldSave = await UIHelper.showSaveBeforeActionDialog(
        context,
        content: AppLocalizations.of(context)!.unsavedChangesInSong,
      );
      if (shouldSave == true) {
        if (!_formKey.currentState!.validate()) {
          cubit.updateAutovalidateMode(AutovalidateMode.always);
          return;
        }
        if (!context.mounted) return;
        if (!await UIHelper.runGuarded(context, cubit.save)) return;
      } else {
        return;
      }
    }

    if (!context.mounted) return;

    if (context.mounted) {
      await SongsUIHelper.showAddSongsToPlaylistModal(
        context: context,
        selectedSongsIds: [songId],
        successMessage: AppLocalizations.of(context)!.addedToPlaylist,
      );
    }
  }
}

/// Starts or stops recording a take of the song.
class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.songId});

  final String songId;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return BlocBuilder<RecordingCubit, RecordingState>(
      buildWhen: (previous, current) =>
          previous.isRecording != current.isRecording,
      builder: (context, state) {
        final color = state.isRecording ? theme.colorScheme.error : null;
        return ElevatedButton(
          onPressed: () => context.read<RecordingCubit>().toggle(songId),
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.scaffoldBackgroundColor,
            foregroundColor: color ?? theme.colorScheme.onSurface,
            elevation: 0,
            shape: const RoundedRectangleBorder(),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          child: Column(
            children: [
              Icon(
                state.isRecording ? Icons.stop_circle_outlined : Icons.mic,
                color: color,
              ),
              const SizedBox(height: 4),
              Text(
                state.isRecording
                    ? localizations.stopRecording
                    : localizations.record,
                textAlign: TextAlign.center,
                overflow: TextOverflow.visible,
                style: theme.textTheme.labelMedium?.copyWith(color: color),
              ),
            ],
          ),
        );
      },
    );
  }
}
