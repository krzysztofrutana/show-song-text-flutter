import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/ad_banner.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/action_bar.dart';
import 'package:pomocnik_wokalisty/helpers/audio_url_helper.dart';
import 'package:pomocnik_wokalisty/helpers/bloc_text_form_field.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/feature_flags.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/helpers/not_found_screen.dart';
import 'package:pomocnik_wokalisty/helpers/readable_width.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/recordings/cubit/recording_cubit.dart';
import 'package:pomocnik_wokalisty/modules/recordings/widgets/recording_widgets.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/song_validator.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/songs_ui_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/lyrics_search.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/cubit/songs_edit_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/audio_file_preview.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/playlistsList/song_playlists_list_component.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/edit/partials/recordingsList/song_recordings_list_component.dart';
import 'package:pomocnik_wokalisty/modules/theme/app_theme.dart';
import 'package:pomocnik_wokalisty/services/audio_download_service.dart';
import 'package:pomocnik_wokalisty/services/audio_file_storage.dart';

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
    // A picked file is copied into the app on save - the picker's cached
    // copy is not needed either way.
    unawaited(FileHelper.clearPickerCache());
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
                    leading: BackButton(
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    title: Text(
                      localizations.editSong,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    // Away from Save in the action row below.
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: Theme.of(context).colorScheme.error,
                        tooltip: localizations.delete,
                        onPressed: () => _confirmDelete(context, cubit),
                      ),
                    ],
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
                                          child: ActionBarButton(
                                            onPressed: () =>
                                                _onSearchClick(context, cubit),
                                            icon: const Icon(Icons.search),
                                            label: localizations.search,
                                          ),
                                        ),
                                        Expanded(
                                          child: ActionBarButton(
                                            onPressed: () =>
                                                _showAddToPlaylistModal(
                                                  context,
                                                  cubit,
                                                  state.uuid,
                                                ),
                                            icon: const Icon(
                                              Icons.playlist_add,
                                            ),
                                            label: localizations
                                                .addToPlaylistSentence,
                                          ),
                                        ),
                                        Expanded(
                                          child: _RecordButton(
                                            songId: state.uuid,
                                          ),
                                        ),
                                        Expanded(
                                          child: ActionBarButton(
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
                                            icon: const Icon(Icons.save),
                                            label: localizations.save,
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
        final hasUrl =
            FeatureFlags.audioLinks &&
            state.audioUrl != null &&
            state.audioUrl!.isNotEmpty;

        return InputDecorator(
          decoration: InputDecoration(
            labelText: FeatureFlags.audioLinks ? loc.audioUrl : loc.audioFile,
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
              if (FeatureFlags.audioLinks) ...[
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
                const SizedBox(height: 8),
                // Always visible - it has to be read before a link is added.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        loc.audioYouTubeNotice,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: state.isImportingAudio
                        ? Text(loc.copyingAudioFile)
                        : Text(
                            hasFile
                                ? loc.audioFileSelected(
                                    AudioFileStorage.displayName(
                                      state.audioFilePath!,
                                    ),
                                  )
                                : loc.audioNoFile,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  IconButton(
                    icon: state.isImportingAudio
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.folder_open),
                    onPressed: hasUrl || state.isImportingAudio
                        ? null
                        : () => _pickAudioFile(cubit),
                    tooltip: loc.audioFile,
                  ),
                  if (hasFile)
                    IconButton(
                      tooltip: loc.removeAudioFile,
                      icon: Icon(
                        Icons.clear,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () => cubit.updateAudioFilePath(null),
                    ),
                ],
              ),
              if (hasFile && state.isAudioFileMissing)
                Text(
                  loc.audioFileNotFound,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (hasFile && !state.isAudioFileMissing)
                AudioFilePreview(
                  key: ValueKey(state.audioFilePath),
                  filePath: state.audioFilePath!,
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

    final path = file.path;
    if (path != null) {
      cubit.updateAudioFilePath(path);
      return;
    }
    // A document without a path (an Android content:// URI) can be read only
    // while the app runs - copy it now, or it would not play after a restart.
    try {
      await cubit.importAudioFile(file.readAsByteStream(), fileName: file.name);
    } catch (error, stackTrace) {
      ErrorReporting.report(error, stackTrace);
      if (mounted) {
        UIHelper.showErrorSnackBar(
          context,
          AppLocalizations.of(context)!.audioFileCopyFailed,
        );
      }
    }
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
    final searchResult = await searchLyrics(
      builderContext,
      author: songEditCubit.state.author,
      title: songEditCubit.state.title,
    );
    if (searchResult == null || !builderContext.mounted) return;
    if (!await SongsUIHelper.confirmReplaceWithFound(
      builderContext,
      currentText: songEditCubit.state.text,
    )) {
      return;
    }

    songEditCubit.updateText(searchResult.text);
    if (searchResult.author case final author? when author.isNotEmpty) {
      songEditCubit.updateAuthor(author);
    }
    if (searchResult.title case final title? when title.isNotEmpty) {
      songEditCubit.updateTitle(title);
    }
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
        return ActionBarButton(
          onPressed: () => context.read<RecordingCubit>().toggle(songId),
          icon: Icon(
            state.isRecording ? Icons.stop_circle_outlined : Icons.mic,
            color: color,
          ),
          label: state.isRecording
              ? localizations.stopRecording
              : localizations.record,
        );
      },
    );
  }
}
