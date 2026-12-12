import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

class FileHelper {
  /// Deletes the file at [path] if it exists. Never throws - a missing or
  /// locked file must not break deleting a song or a recording.
  static Future<void> tryDelete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Cannot delete file $path: $e');
    }
  }

  /// Removes the copies the file picker keeps in the app cache. Call it once
  /// a picked file has been read or copied - otherwise every pick stays on
  /// the device. Never throws.
  static Future<void> clearPickerCache() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } catch (e) {
      debugPrint('Cannot clear the file picker cache: $e');
    }
  }
}
