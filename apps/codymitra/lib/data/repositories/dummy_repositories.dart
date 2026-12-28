import 'package:flutter/material.dart';

import 'package:codymitra/data/repositories/alarm_repository.dart';
import 'package:codymitra/data/repositories/task_repository.dart';
import 'package:codymitra/data/repositories/weather_repository.dart';
import 'package:codymitra/domain/models/alarm.dart';
import 'package:codymitra/domain/models/task.dart';
import 'package:codymitra/domain/models/weather.dart';

// Sample data used until the API in BACKEND_PROMPT.md is ready. Changes are
// kept in memory and lost when the app restarts.

class DummyWeatherRepository implements WeatherRepository {
  @override
  Future<Weather> loadWeather() async => const Weather(
    place: 'Sample city',
    temperatureC: 26,
    feelsLikeC: 28,
    highC: 29,
    lowC: 19,
    condition: WeatherCondition.partlyCloudy,
  );
}

class DummyAlarmRepository implements AlarmRepository {
  DummyAlarmRepository({List<Alarm>? alarms})
    : _alarms = {for (final alarm in alarms ?? _sampleAlarms) alarm.id: alarm};

  static const _sampleAlarms = [
    Alarm(
      id: 'sample-1',
      time: TimeOfDay(hour: 6, minute: 30),
      label: 'Wake up',
      weekdays: {1, 2, 3, 4, 5},
    ),
    Alarm(
      id: 'sample-2',
      time: TimeOfDay(hour: 8, minute: 0),
      label: 'Weekend walk',
      weekdays: {6, 7},
      enabled: false,
    ),
    Alarm(
      id: 'sample-3',
      time: TimeOfDay(hour: 22, minute: 15),
      label: 'Wind down',
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    ),
  ];

  final Map<String, Alarm> _alarms;
  int _nextId = 1;

  @override
  Future<List<Alarm>> loadAlarms() async => _alarms.values.toList();

  @override
  Future<void> saveAlarm(Alarm alarm) async => _alarms[alarm.id] = alarm;

  @override
  Future<void> deleteAlarm(String id) async => _alarms.remove(id);

  @override
  Future<String> newId() async => 'alarm-${_nextId++}';
}

class DummyTaskRepository implements TaskRepository {
  DummyTaskRepository({List<Task>? tasks})
    : _tasks = {
        for (final task in tasks ?? _sampleTasks(DateTime.now())) task.id: task,
      };

  final Map<String, Task> _tasks;
  int _nextId = 1;

  static List<Task> _sampleTasks(DateTime now) {
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
    return [
      const Task(
        id: 'sample-1',
        title: 'Drink water',
        reminderTime: TimeOfDay(hour: 9, minute: 0),
        repeat: Repeat.daily,
      ),
      Task(
        id: 'sample-2',
        title: 'Pay the electricity bill',
        date: day(-1),
        priority: Priority.high,
      ),
      Task(
        id: 'sample-3',
        title: 'Buy groceries',
        details: 'Oats, bananas, coffee and spinach',
        date: day(0),
      ),
      Task(
        id: 'sample-4',
        title: 'Call Amma',
        date: day(1),
        reminderTime: const TimeOfDay(hour: 18, minute: 30),
      ),
      Task(
        id: 'sample-5',
        title: 'Water the plants',
        date: day(0),
        completed: true,
      ),
    ];
  }

  @override
  Future<List<Task>> loadTasks() async => _tasks.values.toList();

  @override
  Future<SaveResult> saveTask(Task task) async {
    final exists = _tasks.containsKey(task.id);
    _tasks[task.id] = task;
    return exists ? SaveResult.updated : SaveResult.inserted;
  }

  @override
  Future<bool> deleteTask(String id) async => _tasks.remove(id) != null;

  @override
  Future<String> newId() async => 'task-${_nextId++}';
}
