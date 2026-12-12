import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/ads/interstitial_ad_service.dart';
import 'package:pomocnik_wokalisty/helpers/connection_helper.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/cubit/song_search_cubit.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/models/search_dialog_result_model.dart';
import 'package:pomocnik_wokalisty/modules/songs/views/common/views/dialogs/search_dialog.dart';
import 'package:pomocnik_wokalisty/webscraping/models/song_to_find_model.dart';
import 'package:pomocnik_wokalisty/webscraping/sources/tekstowo_service.dart';

/// Searches the lyrics of [author] / [title] online - the flow shared by
/// adding, editing and the quick search: checks the connection and the
/// input, shows the search dialog and, after a found text, an ad
/// opportunity. Returns the text the user picked, `null` otherwise.
Future<SearchDialogResultModel?> searchLyrics(
  BuildContext context, {
  required String author,
  required String title,
}) async {
  final localizations = AppLocalizations.of(context)!;
  final tekstowoService = context.read<TekstowoService>();
  final ads = context.read<InterstitialAdService>();

  if (!await ConnectionHelper.checkIfDeviceIsConnectedToInternet()) {
    if (context.mounted) {
      UIHelper.showErrorSnackBar(
        context,
        localizations.noActiveInternetConnection,
      );
    }
    return null;
  }
  if (!context.mounted) return null;

  if (author.trim().isEmpty && title.trim().isEmpty) {
    UIHelper.showErrorSnackBar(
      context,
      localizations.toSearchForTextYouNeedAtLeastTitleOrAuthor,
    );
    return null;
  }

  final result = await showDialog<SearchDialogResultModel>(
    context: context,
    builder: (_) => BlocProvider(
      // A fresh search for every dialog.
      create: (_) => SongSearchCubit(tekstowoService: tekstowoService),
      child: SearchDialog(
        songToFind: SongToFindModel(author, title),
        sourceView: SearchSourceViewEnum.songAddForm,
      ),
    ),
  );
  if (result != null) ads.maybeShow();
  return result;
}
