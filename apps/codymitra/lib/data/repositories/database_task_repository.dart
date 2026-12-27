import 'package:codymitra/data/services/database_service.dart';
import 'package:codymitra/data/repositories/task_repository.dart';
import 'package:codymitra/domain/models/task.dart';

/// Stores tasks in a local SQLite database.
class DatabaseTaskRepository implements TaskRepository {
  DatabaseTaskRepository({required DatabaseService database})
    : _database = database;

  final DatabaseService _database;

  @override
  Future<List<Task>> loadTasks() async {
    final db = await _database.database;
    final rows = await db.query(DatabaseService.tasksTable);
    final tasks = rows.map(taskFromRow).toList();
    tasks.sort((a, b) {
      final edited = (b.lastEdited ?? DateTime(0)).compareTo(
        a.lastEdited ?? DateTime(0),
      );
      if (edited != 0) return edited;
      return a.id.compareTo(b.id);
    });
    return tasks;
  }

  @override
  Future<SaveResult> saveTask(Task task) async {
    final db = await _database.database;
    final row = taskToRow(task);
    final existing = await db.query(
      DatabaseService.tasksTable,
      where: 'id = ?',
      whereArgs: <Object?>[task.id],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert(DatabaseService.tasksTable, row);
      return SaveResult.inserted;
    }
    await db.update(
      DatabaseService.tasksTable,
      row,
      where: 'id = ?',
      whereArgs: <Object?>[task.id],
    );
    return SaveResult.updated;
  }

  @override
  Future<bool> deleteTask(String id) async {
    final db = await _database.database;
    final deleted = await db.delete(
      DatabaseService.tasksTable,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    return deleted > 0;
  }

  @override
  Future<String> newId() async {
    final db = await _database.database;
    final prefix = 'task-';
    for (var counter = 1; counter < 100000; counter++) {
      final candidate = '$prefix$counter';
      final existing = await db.query(
        DatabaseService.tasksTable,
        columns: <String>['id'],
        where: 'id = ?',
        whereArgs: <Object?>[candidate],
        limit: 1,
      );
      if (existing.isEmpty) return candidate;
    }
    return '$prefix${DateTime.now().microsecondsSinceEpoch}';
  }
}
