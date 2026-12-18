import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:path/path.dart' as p;

import '../db/database_service.dart';
import '../models/feedback_entry.dart';
import '../services/storage_service.dart';

/// Coordinates the database and storage layers for the BLoCs.
class FeedbackRepository {
  final DatabaseService _db;
  final StorageService _storage;
  FeedbackRepository(this._db, this._storage);

  /// Copies each attached file into Downloads/RemoteWardFeedback/media and
  /// stores the entry (with the saved locations) in SQLite.
  Future<FeedbackEntry> submit(FeedbackEntry draft) async {
    final ts = draft.createdAt.millisecondsSinceEpoch;
    final saved = <MediaItem>[];
    for (var i = 0; i < draft.media.length; i++) {
      final m = draft.media[i];
      final ext = p.extension(m.path).isEmpty
          ? (m.type == MediaType.video ? '.mp4' : '.jpg')
          : p.extension(m.path).toLowerCase();
      final result = await _storage.saveToDownloads(
        sourcePath: m.path,
        fileName: 'fb_${ts}_${i + 1}$ext',
        mimeType: StorageService.mimeFor(m.path),
        subFolder: 'media',
      );
      saved.add(MediaItem(path: result.displayPath, uri: result.uri, type: m.type));
    }
    final entry = FeedbackEntry(
      ownerEmail: draft.ownerEmail,
      user: draft.user,
      bug: draft.bug,
      media: saved,
      createdAt: draft.createdAt,
    );
    final id = await _db.insertFeedback(entry);
    return FeedbackEntry(
      id: id,
      ownerEmail: entry.ownerEmail,
      user: entry.user,
      bug: entry.bug,
      media: entry.media,
      createdAt: entry.createdAt,
    );
  }

  Future<List<FeedbackEntry>> all() => _db.getAllFeedback();
  Future<int> count() => _db.countFeedback();
  Future<void> delete(int id) => _db.deleteFeedback(id);

  /// Prefills the "User Device" field, e.g. "Samsung SM-A515F · Android 13 (SDK 33)".
  Future<String> describeThisDevice() async {
    final info = DeviceInfoPlugin();
    try {
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        return '${_cap(a.manufacturer)} ${a.model} · Android ${a.version.release} (SDK ${a.version.sdkInt})';
      }
      if (Platform.isIOS) {
        final i = await info.iosInfo;
        return '${i.utsname.machine} · iOS ${i.systemVersion}';
      }
    } catch (_) {}
    return Platform.operatingSystem;
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
