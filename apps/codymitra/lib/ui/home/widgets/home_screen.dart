import 'dart:async';

import 'package:flutter/material.dart';

import 'package:codymitra/data/repositories/alarm_repository.dart';
import 'package:codymitra/data/repositories/task_repository.dart';
import 'package:codymitra/data/repositories/weather_repository.dart';
import 'package:codymitra/domain/models/alarm.dart';
import 'package:codymitra/domain/models/task.dart';
import 'package:codymitra/ui/alarm/widgets/alarm_form_modal.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';
import 'package:codymitra/ui/home/view_models/home_view_model.dart';
import 'package:codymitra/ui/home/widgets/alarm_tile.dart';
import 'package:codymitra/ui/home/widgets/clock_header.dart';
import 'package:codymitra/ui/home/widgets/task_tile.dart';
import 'package:codymitra/ui/home/widgets/weather_card.dart';
import 'package:codymitra/ui/task/widgets/task_form_modal.dart';

/// The first screen: the time and weather, then all alarms and tasks.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.weatherRepository,
    required this.alarmRepository,
    required this.taskRepository,
    this.clock = DateTime.now,
  });

  final WeatherRepository weatherRepository;
  final AlarmRepository alarmRepository;
  final TaskRepository taskRepository;
  final DateTime Function() clock;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeViewModel _viewModel = HomeViewModel(
    weatherRepository: widget.weatherRepository,
    alarmRepository: widget.alarmRepository,
    taskRepository: widget.taskRepository,
  );
  late final AppLifecycleListener _lifecycle;
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = widget.clock();
    _scheduleTick();
    // Timers can pause in the background, so correct the clock on return.
    _lifecycle = AppLifecycleListener(onResume: _tick);
    _viewModel.load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _tick() {
    setState(() => _now = widget.clock());
    _scheduleTick();
  }

  /// Updates the clock just as the next minute starts.
  void _scheduleTick() {
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: 60000 - _now.second * 1000 - _now.millisecond),
      _tick,
    );
  }

  Future<void> _openSheet(WidgetBuilder builder) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: builder,
  );

  void _openAlarm([Alarm? alarm]) => _openSheet(
    (sheet) => AlarmFormModal(
      alarm: alarm,
      onSave: (saved) {
        Navigator.of(sheet).pop();
        _report(_viewModel.saveAlarm(saved));
      },
      onDelete: alarm == null
          ? null
          : () {
              Navigator.of(sheet).pop();
              _report(
                _viewModel.deleteAlarm(alarm),
                message: 'Alarm deleted',
                undo: () => _viewModel.saveAlarm(alarm),
              );
            },
    ),
  );

  void _openTask([Task? task]) {
    final initial = task == null
        ? const TaskDraft()
        : TaskDraft(
            title: task.title,
            details: task.details,
            date: task.date,
            reminderTime: task.reminderTime,
            repeat: task.repeat,
            priority: task.priority,
          );
    _openSheet(
      (sheet) => TaskFormModal(
        initial: initial,
        title: task == null ? 'Add task' : 'Edit task',
        saveLabel: 'Save task',
        onSave: (draft) {
          Navigator.of(sheet).pop();
          _report(_saveDraft(draft, task));
        },
        onDelete: task == null
            ? null
            : () {
                Navigator.of(sheet).pop();
                _report(
                  _viewModel.deleteTask(task),
                  message: 'Task deleted',
                  undo: () => _viewModel.saveTask(task),
                );
              },
      ),
    );
  }

  Future<bool> _saveDraft(TaskDraft draft, Task? task) async =>
      _viewModel.saveTask(
        Task(
          id: task?.id ?? await _viewModel.newTaskId(),
          title: draft.title,
          details: draft.details,
          date: draft.date,
          reminderTime: draft.reminderTime,
          repeat: draft.repeat,
          priority: draft.priority,
          completed: task?.completed ?? false,
          lastEdited: widget.clock(),
        ),
      );

  /// Shows [message] when a change is stored, or an error when it is not.
  Future<void> _report(
    Future<bool> change, {
    String? message,
    Future<bool> Function()? undo,
  }) async {
    final stored = await change;
    if (!mounted || (stored && message == null)) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            stored ? message! : 'Could not save the change. Try again.',
          ),
          persist: false,
          action: stored && undo != null
              ? SnackBarAction(label: 'Undo', onPressed: () => _report(undo()))
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              ClockHeader(now: _now),
              const SizedBox(height: AppSpacing.md),
              _Section(
                name: 'weather',
                state: _viewModel.weatherState,
                onRetry: _viewModel.loadWeather,
                children: [
                  if (_viewModel.weather case final weather?)
                    WeatherCard(weather: weather),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SectionTitle(
                title: 'Alarms',
                addTooltip: 'Add alarm',
                onAdd: _openAlarm,
              ),
              _Section(
                name: 'alarms',
                state: _viewModel.alarmsState,
                onRetry: _viewModel.loadAlarms,
                emptyMessage: 'No alarms yet. Tap + to add one.',
                children: [
                  for (final alarm in _viewModel.alarms)
                    AlarmTile(
                      key: ValueKey('alarm-${alarm.id}'),
                      alarm: alarm,
                      onTap: () => _openAlarm(alarm),
                      onToggle: (enabled) => _report(
                        _viewModel.saveAlarm(alarm.copyWith(enabled: enabled)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SectionTitle(
                title: 'Tasks',
                addTooltip: 'Add task',
                onAdd: _openTask,
              ),
              _Section(
                name: 'tasks',
                state: _viewModel.tasksState,
                onRetry: _viewModel.loadTasks,
                emptyMessage: 'No tasks yet. Tap + to add one.',
                children: [
                  for (final task in _viewModel.tasks)
                    TaskTile(
                      key: ValueKey('task-${task.id}'),
                      task: task,
                      now: _now,
                      onTap: () => _openTask(task),
                      onCompleted: (completed) => _report(
                        _viewModel.saveTask(
                          task.copyWith(
                            completed: completed,
                            lastEdited: widget.clock(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.addTooltip,
    required this.onAdd,
  });

  final String title;
  final String addTooltip;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
        ),
        IconButton(
          tooltip: addTooltip,
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

/// Shows [children], or a loading, error or empty state in their place.
class _Section extends StatelessWidget {
  const _Section({
    required this.name,
    required this.state,
    required this.onRetry,
    required this.children,
    this.emptyMessage = '',
  });

  final String name;
  final LoadState state;
  final VoidCallback onRetry;
  final String emptyMessage;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case LoadState.loading:
        return const Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Center(child: CircularProgressIndicator()),
        );
      case LoadState.failed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Could not load $name.'),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        );
      case LoadState.ready:
        if (children.isEmpty) return Text(emptyMessage);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: children,
        );
    }
  }
}
