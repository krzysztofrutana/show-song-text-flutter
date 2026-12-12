import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/bloc_text_form_field.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/playlists/add/bloc/add_playlist_bloc.dart';
import 'package:pomocnik_wokalisty/modules/playlists/edit/helpers/playlist_edit_validator.dart';

class AddPlaylistDialog extends StatelessWidget with PlaylistEditValidator {
  AddPlaylistDialog({super.key});

  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return BlocBuilder<AddPlaylistBloc, AddPlaylistState>(
      builder: (context, state) {
        return AlertDialog(
          title: Text(localizations.addingPlaylist),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              autovalidateMode: state.autovalidateMode,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  BlocTextFormField<AddPlaylistBloc, AddPlaylistState>(
                    bloc: context.read<AddPlaylistBloc>(),
                    selector: (state) => state.playlist.name,
                    decoration: InputDecoration(
                      hintText: localizations.enterName,
                      labelText: localizations.name,
                    ),
                    validator: (value) => validateName(
                      value,
                      localizations,
                      isNameTaken: context.read<AddPlaylistBloc>().isNameTaken,
                    ),
                    onChanged: (value) => context.read<AddPlaylistBloc>().add(
                      PlaylistAddNameChange(value),
                    ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _onSave(context),
                    autofocus: true,
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () {
                context.read<AddPlaylistBloc>().add(AddPlaylistReset());
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(localizations.yes),
              onPressed: () => _onSave(context),
            ),
          ],
        );
      },
    );
  }

  Future<void> _onSave(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      final addPlaylistBloc = context.read<AddPlaylistBloc>();
      final navigator = Navigator.of(context);

      // The caller opens the new playlist - only after it is stored.
      late final String playlistId;
      final saved = await UIHelper.runGuarded(
        context,
        () async => playlistId = await addPlaylistBloc.save(),
      );
      if (!saved) return;

      addPlaylistBloc.add(AddPlaylistReset());
      navigator.pop(playlistId);
    } else {
      context.read<AddPlaylistBloc>().add(
        const AddPlaylistUpdateAutovalidateMode(AutovalidateMode.always),
      );
    }
  }
}
