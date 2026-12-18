import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

class SavedFile {
  /// Human-readable location, e.g. "Download/RemoteWardFeedback/media/12_1.jpg".
  final String displayPath;

  /// content:// URI from MediaStore (Android 10+), or a file path on older Android.
  final String? uri;
  const SavedFile(this.displayPath, this.uri);
}

/// Scoped storage: saves media and the exported CSV into the public
/// Downloads folder through Android's MediaStore API (see MainActivity.kt).
/// No broad storage permission is needed on Android 10+.
class StorageService {
  static const _channel = MethodChannel('remoteward/downloads');
  static const rootFolder = 'RemoteWardFeedback';

  Future<SavedFile> saveToDownloads({
    required String sourcePath,
    required String fileName,
    required String mimeType,
    String subFolder = '',
  }) async {
    if (!Platform.isAndroid) {
      // iOS/desktop fallback: keep a copy in the app documents directory.
      final target = File(p.join(File(sourcePath).parent.path, fileName));
      await File(sourcePath).copy(target.path);
      return SavedFile(target.path, target.path);
    }
    final relative = subFolder.isEmpty ? rootFolder : '$rootFolder/$subFolder';
    final res = await _channel.invokeMapMethod<String, String>('saveToDownloads', {
      'sourcePath': sourcePath,
      'fileName': fileName,
      'mimeType': mimeType,
      'relativeDir': relative,
    });
    if (res == null) throw Exception('Could not save $fileName');
    return SavedFile(res['displayPath'] ?? 'Download/$relative/$fileName', res['uri']);
  }

  static String mimeFor(String path) {
    final ext = p.extension(path).toLowerCase();
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      case '.mp4':
        return 'video/mp4';
      case '.mov':
        return 'video/quicktime';
      case '.3gp':
        return 'video/3gpp';
      case '.mkv':
        return 'video/x-matroska';
      case '.csv':
        return 'text/csv';
      default:
        return 'image/jpeg';
    }
  }
}
