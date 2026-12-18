import 'package:csv/csv.dart';
import 'package:feedback_app/data/models/feedback_entry.dart';
import 'package:feedback_app/data/services/export_service.dart';
import 'package:feedback_app/data/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CSV has the required columns and one row per entry', () {
    final svc = ExportService(StorageService());
    const owner = DeviceOwner(uid: 'u1', email: 'owner@gmail.com', name: 'Owner');
    final csv = svc.buildCsv(owner, [
      FeedbackEntry(
        id: 1,
        ownerEmail: owner.email,
        user: const UserDetails(name: 'Asha', email: 'asha@x.com', contact: '9876543210'),
        bug: const BugReport(title: 'Crash on pay', description: 'Tap pay, app closes', device: 'Pixel 7', severity: 'High'),
        media: const [MediaItem(path: 'Download/RemoteWardFeedback/media/fb_1_1.jpg', type: MediaType.image)],
        createdAt: DateTime(2026, 12, 18),
      ),
    ]);
    final rows = const CsvToListConverter(eol: '\r\n').convert(csv);
    expect(rows.first, ExportService.headers);
    expect(rows.length, 2);
    expect(rows[1][0], 'Owner <owner@gmail.com>');
    expect(rows[1][2], '[High] Crash on pay');
    expect((rows[1][4] as String).contains('fb_1_1.jpg'), isTrue);
  });
}
