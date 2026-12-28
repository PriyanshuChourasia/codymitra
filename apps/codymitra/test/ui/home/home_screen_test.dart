import 'package:codymitra/data/repositories/dummy_repositories.dart';
import 'package:codymitra/data/repositories/weather_repository.dart';
import 'package:codymitra/domain/models/alarm.dart';
import 'package:codymitra/domain/models/task.dart';
import 'package:codymitra/domain/models/weather.dart';
import 'package:codymitra/ui/alarm/widgets/alarm_form_modal.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';
import 'package:codymitra/ui/home/widgets/home_screen.dart';
import 'package:codymitra/ui/task/widgets/task_form_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailsOnceWeather implements WeatherRepository {
  bool _failed = false;

  @override
  Future<Weather> loadWeather() async {
    if (!_failed) {
      _failed = true;
      throw Exception('offline');
    }
    return DummyWeatherRepository().loadWeather();
  }
}

void main() {
  Future<void> pumpHome(
    WidgetTester tester, {
    WeatherRepository? weather,
    List<Alarm>? alarms,
    List<Task>? tasks,
    DateTime Function()? clock,
    Size size = const Size(400, 1600),
    double textScale = 1,
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light,
        home: HomeScreen(
          weatherRepository: weather ?? DummyWeatherRepository(),
          alarmRepository: DummyAlarmRepository(alarms: alarms),
          taskRepository: DummyTaskRepository(tasks: tasks),
          clock: clock ?? DateTime.now,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('shows time, weather, alarms and tasks in order', (tester) async {
    await pumpHome(tester, clock: () => DateTime(2026, 12, 27, 9, 5));

    expect(find.text('Good morning'), findsOneWidget);
    expect(find.text('Sunday, December 27, 2026'), findsOneWidget);
    expect(find.text('Wake up · Weekdays'), findsOneWidget);
    expect(top(tester, '9:05 AM'), lessThan(top(tester, 'Sample city')));
    expect(top(tester, 'Sample city'), lessThan(top(tester, 'Alarms')));
    expect(top(tester, 'Alarms'), lessThan(top(tester, 'Tasks')));
    expect(
      top(tester, 'Pay the electricity bill'),
      lessThan(top(tester, 'Drink water')),
    );
  });

  testWidgets('moves the clock when the minute changes', (tester) async {
    var now = DateTime(2026, 12, 27, 9, 5, 50);
    await pumpHome(tester, clock: () => now);

    now = DateTime(2026, 12, 27, 9, 6);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('9:06 AM'), findsOneWidget);
  });

  testWidgets('a weather failure keeps the lists and can be retried', (
    tester,
  ) async {
    await pumpHome(tester, weather: _FailsOnceWeather());
    expect(find.text('Could not load weather.'), findsOneWidget);
    expect(find.text('Drink water'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Sample city'), findsOneWidget);
  });

  testWidgets('shows empty states', (tester) async {
    await pumpHome(tester, alarms: [], tasks: []);
    expect(find.text('No alarms yet. Tap + to add one.'), findsOneWidget);
    expect(find.text('No tasks yet. Tap + to add one.'), findsOneWidget);
  });

  testWidgets('adds, turns off, deletes and restores an alarm', (tester) async {
    await pumpHome(tester, alarms: []);
    await tester.tap(find.byTooltip('Add alarm'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Gym');
    await tester.tap(find.text('Mon'));
    await tester.tap(find.text('Save alarm'));
    await tester.pumpAndSettle();
    expect(find.text('Gym · Mon'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.tap(find.text('Gym · Mon'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete alarm'));
    await tester.pumpAndSettle();
    expect(find.text('Gym · Mon'), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Gym · Mon'), findsOneWidget);
  });

  testWidgets('adds, completes, edits and deletes a task', (tester) async {
    await pumpHome(tester, tasks: []);
    await tester.tap(find.byTooltip('Add task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a task name.'), findsOneWidget);

    await tester.enterText(find.byKey(TaskFormModal.titleFieldKey), 'Read');
    await tester.tap(find.text('Tomorrow'));
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(TaskFormModal.titleFieldKey),
      'Read a book',
    );
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    expect(find.text('Read a book'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.text('Read a book'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete task'));
    await tester.pumpAndSettle();
    expect(find.text('Read a book'), findsNothing);
  });

  testWidgets('rejects a one-time reminder in the past', (tester) async {
    await pumpHome(
      tester,
      tasks: [
        Task(
          id: 'old',
          title: 'Old',
          date: DateTime(2020),
          reminderTime: const TimeOfDay(hour: 9, minute: 0),
        ),
      ],
    );
    await tester.tap(find.text('Old'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save task'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This time is in the past.'), findsOneWidget);
    expect(find.byType(TaskFormModal), findsOneWidget);
  });

  for (final (name, theme) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('fits 320 px with 200% text in the $name theme', (
      tester,
    ) async {
      await pumpHome(
        tester,
        size: const Size(320, 640),
        textScale: 2,
        theme: theme,
      );
      for (final (tooltip, form) in [
        ('Add alarm', AlarmFormModal),
        ('Add task', TaskFormModal),
      ]) {
        await tester.scrollUntilVisible(find.byTooltip(tooltip), 200);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
        expect(find.byType(form), findsOneWidget);
        await tester.tap(find.byTooltip('Cancel'));
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(find.text('Water the plants'), 200);
      expect(tester.takeException(), isNull);
    });
  }
}
