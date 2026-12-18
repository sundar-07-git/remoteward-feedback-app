import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/feedback_entry.dart';

/// The only class that talks to SQLite. Everything else goes through
/// [FeedbackRepository], which receives this service via get_it.
class DatabaseService {
  static const _dbName = 'remoteward_feedback.db';
  static const _version = 1;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _dbName),
      version: _version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE owner (
            uid TEXT PRIMARY KEY,
            email TEXT NOT NULL,
            name TEXT NOT NULL,
            registered_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE feedback (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            owner_email TEXT NOT NULL,
            user_name TEXT NOT NULL,
            user_email TEXT NOT NULL,
            user_contact TEXT NOT NULL,
            bug_title TEXT NOT NULL,
            bug_description TEXT NOT NULL,
            bug_severity TEXT NOT NULL,
            user_device TEXT NOT NULL,
            created_at TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE media (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            feedback_id INTEGER NOT NULL REFERENCES feedback(id) ON DELETE CASCADE,
            path TEXT NOT NULL,
            uri TEXT,
            type TEXT NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_media_feedback ON media(feedback_id)');
      },
    );
  }

  // ---- Owner ---------------------------------------------------------------

  Future<DeviceOwner?> getOwner() async {
    final db = await database;
    final rows = await db.query('owner', limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return DeviceOwner(uid: r['uid'] as String, email: r['email'] as String, name: r['name'] as String);
  }

  Future<void> registerOwner(DeviceOwner owner) async {
    final db = await database;
    await db.insert(
      'owner',
      {
        'uid': owner.uid,
        'email': owner.email,
        'name': owner.name,
        'registered_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // ---- Feedback -------------------------------------------------------------

  /// Inserts the entry and its media in one transaction so we never store a
  /// half-written feedback.
  Future<int> insertFeedback(FeedbackEntry e) async {
    final db = await database;
    return db.transaction((txn) async {
      final id = await txn.insert('feedback', {
        'owner_email': e.ownerEmail,
        'user_name': e.user.name,
        'user_email': e.user.email,
        'user_contact': e.user.contact,
        'bug_title': e.bug.title,
        'bug_description': e.bug.description,
        'bug_severity': e.bug.severity,
        'user_device': e.bug.device,
        'created_at': e.createdAt.toIso8601String(),
      });
      for (final m in e.media) {
        await txn.insert('media', {
          'feedback_id': id,
          'path': m.path,
          'uri': m.uri,
          'type': m.type.name,
        });
      }
      return id;
    });
  }

  Future<List<FeedbackEntry>> getAllFeedback() async {
    final db = await database;
    final rows = await db.query('feedback', orderBy: 'created_at DESC');
    final mediaRows = await db.query('media');
    final byFeedback = <int, List<MediaItem>>{};
    for (final m in mediaRows) {
      byFeedback.putIfAbsent(m['feedback_id'] as int, () => []).add(MediaItem(
            path: m['path'] as String,
            uri: m['uri'] as String?,
            type: (m['type'] as String) == 'video' ? MediaType.video : MediaType.image,
          ));
    }
    return rows
        .map((r) => FeedbackEntry(
              id: r['id'] as int,
              ownerEmail: r['owner_email'] as String,
              user: UserDetails(
                name: r['user_name'] as String,
                email: r['user_email'] as String,
                contact: r['user_contact'] as String,
              ),
              bug: BugReport(
                title: r['bug_title'] as String,
                description: r['bug_description'] as String,
                device: r['user_device'] as String,
                severity: r['bug_severity'] as String,
              ),
              media: byFeedback[r['id'] as int] ?? const [],
              createdAt: DateTime.parse(r['created_at'] as String),
            ))
        .toList();
  }

  Future<int> countFeedback() async {
    final db = await database;
    return Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM feedback')) ?? 0;
  }

  Future<void> deleteFeedback(int id) async {
    final db = await database;
    await db.delete('feedback', where: 'id = ?', whereArgs: [id]);
  }
}
