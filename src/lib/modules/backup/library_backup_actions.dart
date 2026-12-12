import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pomocnik_wokalisty/helpers/error_reporting.dart';
import 'package:pomocnik_wokalisty/helpers/file_helper.dart';
import 'package:pomocnik_wokalisty/helpers/ui_helper.dart';
import 'package:pomocnik_wokalisty/l10n/generated/app_localizations.dart';
import 'package:pomocnik_wokalisty/services/library_backup_service.dart';

/// Export and import of the library, started from the drawer.
///
/// [context] must outlive the drawer (e.g. the navigator's context) - the
/// drawer is closed before the file dialogs open.
abstract final class LibraryBackupActions {
  static Future<void> export(BuildContext context) async {
    final service = context.read<LibraryBackupService>();
    final localizations = AppLocalizations.of(context)!;
    try {
      final saved = await FilePicker.saveFile(
        fileName: service.fileName(),
        bytes: Uint8List.fromList(utf8.encode(service.exportJson())),
        mimeType: 'application/json',
      );
      if (saved == null || !context.mounted) return;
      UIHelper.showSuccessSnackBar(context, localizations.libraryExported);
    } catch (error, stackTrace) {
      ErrorReporting.report(error, stackTrace);
      if (context.mounted) {
        UIHelper.showErrorSnackBar(context, localizations.libraryExportFailed);
      }
    }
  }

  static Future<void> import(BuildContext context) async {
    final service = context.read<LibraryBackupService>();
    final localizations = AppLocalizations.of(context)!;

    final confirmed = await UIHelper.showConfirmDialog(
      context: context,
      title: localizations.importLibrary,
      content: localizations.importLibraryExplanation,
      confirmLabel: localizations.importAction,
    );
    if (confirmed != true || !context.mounted) return;

    try {
      // Any type - Android does not know a JSON file type for the picker,
      // the content is checked instead.
      final file = await FilePicker.pickFile();
      if (file == null) return;
      if ((await file.length() ?? 0) > LibraryBackupService.maxFileBytes) {
        throw const InvalidBackupException('too large');
      }
      final json = utf8.decode(await file.readAsBytes(), allowMalformed: true);
      final result = await service.importJson(json);
      if (!context.mounted) return;
      UIHelper.showSuccessSnackBar(
        context,
        localizations.libraryImported(
          result.songsAdded,
          result.playlistsAdded,
          result.songsUpdated + result.playlistsUpdated,
          result.skipped,
        ),
      );
    } on InvalidBackupException {
      if (context.mounted) {
        UIHelper.showErrorSnackBar(context, localizations.invalidBackupFile);
      }
    } catch (error, stackTrace) {
      ErrorReporting.report(error, stackTrace);
      if (context.mounted) {
        UIHelper.showErrorSnackBar(context, localizations.libraryImportFailed);
      }
    } finally {
      // The picked file was read - its cached copy is not needed.
      unawaited(FileHelper.clearPickerCache());
    }
  }
}
