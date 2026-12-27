import 'package:flutter/material.dart';

/// How often a task repeats.
enum Repeat {
  /// The task happens once.
  never,

  /// The task is unfinished again each new day.
  daily,
}

/// How important a task is.
enum Priority {
  /// The usual priority.
  normal,

  /// A task the user wants to see first.
  high,
}

/// A single task kept on the phone.
class Task {
  const Task({
    required this.id,
    required this.title,
    this.details = '',
    this.date,
    this.reminderTime,
    this.repeat = Repeat.never,
    this.priority = Priority.normal,
    this.completed = false,
    this.lastEdited,
  });

  final String id;

  /// The task name. At least one character after trimming.
  final String title;

  /// Optional extra notes for the task.
  final String details;

  /// The day the task is due. Null when the user has not chosen one.
  final DateTime? date;

  /// The local time of the reminder. Null when the task has no reminder.
  final TimeOfDay? reminderTime;

  final Repeat repeat;

  final Priority priority;

  /// True when the task is finished.
  final bool completed;

  /// When the task was last changed. Null before the task is saved.
  final DateTime? lastEdited;

  Task copyWith({
    String? title,
    String? details,
    DateTime? date,
    TimeOfDay? reminderTime,
    Repeat? repeat,
    Priority? priority,
    bool? completed,
    DateTime? lastEdited,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      details: details ?? this.details,
      date: date ?? this.date,
      reminderTime: reminderTime ?? this.reminderTime,
      repeat: repeat ?? this.repeat,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      lastEdited: lastEdited ?? this.lastEdited,
    );
  }
}
