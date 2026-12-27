import 'package:flutter/material.dart';

import 'package:codymitra/domain/models/task.dart';

/// The result of saving a task.
enum SaveResult {
  /// A task was inserted.
  inserted,

  /// A task with the same id was replaced.
  updated,
}

/// Storage for tasks. The app uses the database version through the
/// repository; tests can pass a fake.
abstract interface class TaskRepository {
  /// Returns every task, newest change first.
  Future<List<Task>> loadTasks();

  /// Inserts or replaces one task. Returns whether it was inserted or updated.
  Future<SaveResult> saveTask(Task task);

  /// Deletes one task by id. Returns true when a task was removed.
  Future<bool> deleteTask(String id);

  /// Returns a new unique id for a task that is not saved yet.
  Future<String> newId();
}

/// Turns a stored row into a task and back.
Task taskFromRow(Map<String, Object?> row) {
  return Task(
    id: row['id']! as String,
    title: row['title']! as String,
    details: (row['details'] as String?) ?? '',
    date: _parseDateTime(row['date']),
    reminderTime: _parseTimeOfDay(row['reminder_time']),
    repeat: Repeat.values.byName(row['repeat']! as String),
    priority: Priority.values.byName(row['priority']! as String),
    completed: (row['completed'] as int? ?? 0) == 1,
    lastEdited: _parseDateTime(row['last_edited']),
  );
}

Map<String, Object?> taskToRow(Task task) {
  return <String, Object?>{
    'id': task.id,
    'title': task.title,
    'details': task.details,
    'date': task.date?.toUtc().toIso8601String(),
    'reminder_time': _timeOfDayToMinutes(task.reminderTime),
    'repeat': task.repeat.name,
    'priority': task.priority.name,
    'completed': task.completed ? 1 : 0,
    'last_edited': task.lastEdited?.toUtc().toIso8601String(),
  };
}

DateTime? _parseDateTime(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}

TimeOfDay? _parseTimeOfDay(Object? value) {
  final minutes = int.tryParse(value?.toString() ?? '');
  if (minutes == null) return null;
  return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

String? _timeOfDayToMinutes(TimeOfDay? time) {
  if (time == null) return null;
  return '${time.hour * 60 + time.minute}';
}
