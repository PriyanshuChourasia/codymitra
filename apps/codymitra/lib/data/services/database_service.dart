import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens and closes the local task database.
class DatabaseService {
  DatabaseService({DatabaseFactory? factory, String? path})
    : _factory = factory ?? databaseFactory,
      _path = path;

  final DatabaseFactory _factory;
  final String? _path;

  Database? _database;

  /// The version used when creating the tasks table. Raises a clear error if
  /// the app later needs a different shape.
  static const int schemaVersion = 1;

  static const String tasksTable = 'tasks';

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;

    final path =
        _path ?? p.join(await _factory.getDatabasesPath(), 'codymitra.db');
    final opened = await _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $tasksTable (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              details TEXT NOT NULL DEFAULT '',
              date TEXT,
              reminder_time TEXT,
              repeat TEXT NOT NULL,
              priority TEXT NOT NULL,
              completed INTEGER NOT NULL DEFAULT 0,
              last_edited TEXT
            )
          ''');
          await db.execute(
            'CREATE INDEX tasks_date_index ON $tasksTable (date, completed)',
          );
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          throw Exception(
            'Tasks schema changed from $oldVersion to $newVersion',
          );
        },
      ),
    );
    _database = opened;
    return _database!;
  }

  /// Closes the database. Safe to call when it is already closed.
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
