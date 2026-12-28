import 'package:flutter/material.dart';

import 'package:codymitra/data/repositories/alarm_repository.dart';
import 'package:codymitra/data/repositories/task_repository.dart';
import 'package:codymitra/data/repositories/weather_repository.dart';
import 'package:codymitra/domain/models/alarm.dart';
import 'package:codymitra/domain/models/task.dart';
import 'package:codymitra/domain/models/weather.dart';

enum LoadState { loading, ready, failed }

/// Loads and changes the weather, alarms and tasks on the home screen.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required WeatherRepository weatherRepository,
    required AlarmRepository alarmRepository,
    required TaskRepository taskRepository,
  }) : _weatherRepository = weatherRepository,
       _alarmRepository = alarmRepository,
       _taskRepository = taskRepository;

  final WeatherRepository _weatherRepository;
  final AlarmRepository _alarmRepository;
  final TaskRepository _taskRepository;
  bool _disposed = false;

  Weather? weather;
  List<Alarm> alarms = const [];
  List<Task> tasks = const [];

  LoadState weatherState = LoadState.loading;
  LoadState alarmsState = LoadState.loading;
  LoadState tasksState = LoadState.loading;

  /// Loads each section on its own, so one failure does not hide the others.
  Future<void> load() =>
      Future.wait([loadWeather(), loadAlarms(), loadTasks()]);

  Future<void> loadWeather() => _load(
    (state) => weatherState = state,
    () async => weather = await _weatherRepository.loadWeather(),
  );

  Future<void> loadAlarms() =>
      _load((state) => alarmsState = state, _refreshAlarms);

  Future<void> loadTasks() =>
      _load((state) => tasksState = state, _refreshTasks);

  /// Saves [alarm], giving it an id when it is new.
  Future<bool> saveAlarm(Alarm alarm) => _change(() async {
    final saved = alarm.id.isNotEmpty
        ? alarm
        : Alarm(
            id: await _alarmRepository.newId(),
            time: alarm.time,
            label: alarm.label,
            weekdays: alarm.weekdays,
            enabled: alarm.enabled,
          );
    await _alarmRepository.saveAlarm(saved);
    await _refreshAlarms();
  });

  Future<bool> deleteAlarm(Alarm alarm) => _change(() async {
    await _alarmRepository.deleteAlarm(alarm.id);
    await _refreshAlarms();
  });

  Future<String> newTaskId() => _taskRepository.newId();

  Future<bool> saveTask(Task task) => _change(() async {
    await _taskRepository.saveTask(task);
    await _refreshTasks();
  });

  Future<bool> deleteTask(Task task) => _change(() async {
    await _taskRepository.deleteTask(task.id);
    await _refreshTasks();
  });

  Future<void> _refreshAlarms() async {
    alarms = await _alarmRepository.loadAlarms()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  Future<void> _refreshTasks() async {
    tasks = await _taskRepository.loadTasks()
      ..sort(_compareTasks);
  }

  Future<void> _load(
    void Function(LoadState) setState,
    Future<void> Function() action,
  ) async {
    setState(LoadState.loading);
    _notify();
    try {
      await action();
      setState(LoadState.ready);
    } on Exception {
      setState(LoadState.failed);
    }
    _notify();
  }

  /// Runs a change and returns false when it could not be stored.
  Future<bool> _change(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on Exception {
      return false;
    } finally {
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Unfinished first, then by day, time, priority and title.
int _compareTasks(Task a, Task b) {
  if (a.completed != b.completed) return a.completed ? 1 : -1;
  final today = DateUtils.dateOnly(DateTime.now());
  DateTime day(Task task) =>
      task.repeat == Repeat.daily ? today : task.date ?? today;
  int minutes(Task task) {
    final time = task.reminderTime;
    return time == null ? 24 * 60 : time.hour * 60 + time.minute;
  }

  for (final order in [
    day(a).compareTo(day(b)),
    minutes(a).compareTo(minutes(b)),
    b.priority.index.compareTo(a.priority.index),
  ]) {
    if (order != 0) return order;
  }
  return a.title.compareTo(b.title);
}
