import 'package:flutter/material.dart';

import 'package:codymitra/data/repositories/dummy_repositories.dart';
import 'package:codymitra/ui/core/themes/app_theme.dart';
import 'package:codymitra/ui/home/widgets/home_screen.dart';
import 'package:codymitra/ui/splash/widgets/splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodyMitra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: SplashScreen(
        // Replace the dummy repositories here when the API is ready.
        next: HomeScreen(
          weatherRepository: DummyWeatherRepository(),
          alarmRepository: DummyAlarmRepository(),
          taskRepository: DummyTaskRepository(),
        ),
      ),
    );
  }
}
