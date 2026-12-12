import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/ad_banner.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/app_router.dart';
import 'package:pomocnik_wokalisty/helpers/bloc_text_form_field.dart';
import 'package:pomocnik_wokalisty/helpers/connection_helper.dart';
import 'package:pomocnik_wokalisty/helpers/readable_width.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/song_validator.dart';
import 'package:pomocnik_wokalisty/modules/songs/helpers/songs_ui_helper.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/add/cubit/songs_add_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/cubit/song_search_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/models/search_dialog_result_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/views/dialogs/search_dialog.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';

class SongsAdd extends StatefulWidget {
  const SongsAdd({super.key, this.cubit});

  final SongsAddCubit? cubit;

  @override
  State<SongsAdd> createState() => _SongsAddState();
}

class _SongsAddState extends State<SongsAdd> with SongValidator {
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
          widget.cubit ?? SongsAddCubit(songsRepository: context.read()),
      child: BlocBuilder<SongsAddCubit, SongsAddState>(
        // Fields and the audio section rebuild themselves - the screen only
        // when the edited item or the validation mode changes, not on every
        // typed letter.
        buildWhen: (previous, current) =>
            previous.uuid != current.uuid ||
            previous.autovalidateMode != current.autovalidateMode,
        builder: (context, state) {
          final cubit = context.read<SongsAddCubit>();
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
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                title: Text(
                  localizations.addSong,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              body: ReadableWidth(
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            child: Column(
                              children: [
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: () => _onSearchClick(
                                            context,
                                            cubit,
                                            localizations,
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
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.search),
                                              const SizedBox(height: 4),
                                              FittedBox(
                                                child: Text(
                                                  localizations.search,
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
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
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
                                          onPressed: () =>
                                              Navigator.of(context).maybePop(),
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
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.cancel_outlined),
                                              const SizedBox(height: 4),
                                              FittedBox(
                                                child: Text(
                                                  localizations.cancel,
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
                                  autovalidateMode: state.autovalidateMode,
                                  child: Column(
                                    children: [
                                      BlocTextFormField<
                                        SongsAddCubit,
                                        SongsAddState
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
                                        SongsAddCubit,
                                        SongsAddState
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
                                        SongsAddCubit,
                                        SongsAddState
                                      >(
                                        bloc: cubit,
                                        selector: (state) => state.text,
                                        validator: (value) =>
                                            validateText(value, localizations),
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
          );
        },
      ),
    );
  }

  Future<void> _saveSong(
    BuildContext context,
    SongsAddCubit songAddCubit,
  ) async {
    late final String songId;
    final saved = await UIHelper.runGuarded(
      context,
      () async => songId = await songAddCubit.save(),
    );

    if (saved && context.mounted) {
      context.pushReplacement(AppRoutes.song(songId));
    }
  }

  Future<void> _onSearchClick(
    BuildContext builderContext,
    SongsAddCubit songAddCubit,
    AppLocalizations localizations,
  ) async {
    if (!await ConnectionHelper.checkIfDeviceIsConnectedToInternet()) {
      if (builderContext.mounted) {
        _showNotConnectedInfo(localizations);
      }
      return;
    }

    if (!builderContext.mounted) return;

    if (songAddCubit.state.author.isEmpty && songAddCubit.state.title.isEmpty) {
      if (builderContext.mounted) {
        _showInvalidSearchData(localizations);
      }
      return;
    }

    final songToFind = SongToFindModel(
      songAddCubit.state.author,
      songAddCubit.state.title,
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
              currentText: songAddCubit.state.text,
            )) {
          return;
        }
        songAddCubit.updateText(searchResult.text);

        if (searchResult.author != null &&
            searchResult.author!.isNotEmpty &&
            searchResult.author != songAddCubit.state.author) {
          songAddCubit.updateAuthor(searchResult.author);
        }

        if (searchResult.title != null &&
            searchResult.title!.isNotEmpty &&
            searchResult.title != songAddCubit.state.title) {
          songAddCubit.updateTitle(searchResult.title);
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
}
