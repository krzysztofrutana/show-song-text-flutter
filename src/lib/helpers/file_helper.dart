import 'dart:io';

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
}
