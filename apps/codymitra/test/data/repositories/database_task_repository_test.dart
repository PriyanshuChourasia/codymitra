import 'package:codymitra/data/repositories/database_task_repository.dart';
import 'package:codymitra/data/repositories/task_repository.dart';
import 'package:codymitra/domain/models/task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

import 'package:codymitra/data/services/database_service.dart';

/// Opens the in-memory SQLite database in tests.
Future<DatabaseTaskRepository> openTestRepository() async {
  ffi.sqfliteFfiInit();
  await ffi.databaseFactoryFfi.deleteDatabase(inMemoryDatabasePath);
  final db = await ffi.databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE tasks (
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
          'CREATE INDEX tasks_date_index ON tasks (date, completed)',
        );
      },
    ),
  );
  return DatabaseTaskRepository(database: _FakeDatabaseService(db));
}

/// Gives the repository the open test database.
class _FakeDatabaseService implements DatabaseService {
  _FakeDatabaseService(this._db);

  final ffi.Database _db;

  @override
  Future<ffi.Database> get database => Future.value(_db);

  @override
  Future<void> close() async {}
}

Task sample(String id, {String title = 'Task', DateTime? lastEdited}) =>
    Task(id: id, title: title, lastEdited: lastEdited ?? DateTime(2026, 1, 1));

void main() {
  late DatabaseTaskRepository repository;

  /// Opens a fresh, empty database for every test.
  setUp(() async {
    repository = await openTestRepository();
  });

  test('save and load returns one task with all fields', () async {
    final result = await repository.saveTask(
      Task(
        id: 'task-1',
        title: 'Buy oats',
        details: 'Only the good kind',
        date: DateTime(2026, 3, 4),
        reminderTime: const TimeOfDay(hour: 7, minute: 30),
        repeat: Repeat.daily,
        priority: Priority.high,
        lastEdited: DateTime(2026, 3, 1, 10),
      ),
    );
    expect(result, SaveResult.inserted);

    final tasks = await repository.loadTasks();
    expect(tasks, hasLength(1));
    final task = tasks.single;
    expect(task.id, 'task-1');
    expect(task.title, 'Buy oats');
    expect(task.details, 'Only the good kind');
    expect(task.date, DateTime(2026, 3, 4));
    expect(task.reminderTime, const TimeOfDay(hour: 7, minute: 30));
    expect(task.repeat, Repeat.daily);
    expect(task.priority, Priority.high);
    expect(task.completed, isFalse);
  });

  test('save again updates instead of duplicating', () async {
    final first = Task(
      id: 'task-1',
      title: 'First',
      lastEdited: DateTime(2026, 1, 1),
    );
    await repository.saveTask(first);
    final updated = first.copyWith(
      title: 'Second',
      lastEdited: DateTime(2026, 2, 1),
    );
    final result = await repository.saveTask(updated);

    expect(result, SaveResult.updated);
    final tasks = await repository.loadTasks();
    expect(tasks, hasLength(1));
    expect(tasks.single.title, 'Second');
  });

  test('load returns newest edit first', () async {
    await repository.saveTask(sample('a', lastEdited: DateTime(2026, 1, 1)));
    await repository.saveTask(sample('b', lastEdited: DateTime(2026, 1, 3)));
    await repository.saveTask(sample('c', lastEdited: DateTime(2026, 1, 2)));

    final tasks = await repository.loadTasks();
    expect(tasks.map((task) => task.id).toList(), ['b', 'c', 'a']);
  });

  test('delete removes one task', () async {
    await repository.saveTask(sample('task-1'));
    await repository.saveTask(sample('b'));

    expect(await repository.deleteTask('task-1'), isTrue);
    expect(await repository.deleteTask('task-1'), isFalse);
    final remaining = await repository.loadTasks();
    expect(remaining, hasLength(1));
    expect(remaining.single.id, 'b');
  });

  test('newId returns a free id after saves', () async {
    await repository.saveTask(sample('task-1'));
    await repository.saveTask(sample('task-2'));

    final id = await repository.newId();
    expect(id, 'task-3');
    expect(id, isNot(contains('task-1')));
  });
}
