import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/feedback_entry.dart';
import 'storage_service.dart';

/// Builds the CSV in the format requested by RemoteWard and saves it to
/// Downloads/RemoteWardFeedback via scoped storage.
///
/// Columns: Device Owner | User Details | Bug/Issue | User Device | Description and Media Links
class ExportService {
  final StorageService _storage;
  ExportService(this._storage);

  static const headers = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  String buildCsv(DeviceOwner owner, List<FeedbackEntry> entries) {
    final rows = <List<String>>[
      headers,
      for (final e in entries)
        [
          '${owner.name} <${owner.email}>',
          'Name: ${e.user.name}\nEmail: ${e.user.email}\nContact: ${e.user.contact}',
          '[${e.bug.severity}] ${e.bug.title}',
          e.bug.device,
          [
            e.bug.description,
            if (e.media.isNotEmpty) '',
            if (e.media.isNotEmpty) 'Media:',
            for (final m in e.media) '- ${m.path}${m.uri != null ? ' (${m.uri})' : ''}',
            '',
            'Submitted: ${e.createdAt.toIso8601String()}',
          ].join('\n'),
        ],
    ];
    // CRLF + quoting handled by the csv package so multi-line cells open
    // correctly in Excel / Google Sheets.
    return const ListToCsvConverter(eol: '\r\n').convert(rows);
  }

  Future<SavedFile> exportToDownloads(DeviceOwner owner, List<FeedbackEntry> entries) async {
    final csv = buildCsv(owner, entries);
    final tmpDir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final fileName = 'feedback_export_$stamp.csv';
    final tmp = File(p.join(tmpDir.path, fileName));
    // UTF-8 BOM so Excel shows non-English characters correctly.
    await tmp.writeAsString('\uFEFF$csv');
    final saved = await _storage.saveToDownloads(
      sourcePath: tmp.path,
      fileName: fileName,
      mimeType: 'text/csv',
      subFolder: 'exports',
    );
    await tmp.delete().catchError((_) => tmp);
    return saved;
  }
}
