import 'package:codymitra/domain/models/alarm.dart';

/// Storage for alarms.
abstract interface class AlarmRepository {
  Future<List<Alarm>> loadAlarms();

  /// Adds [alarm], or replaces the stored alarm with the same id.
  Future<void> saveAlarm(Alarm alarm);

  Future<void> deleteAlarm(String id);

  /// Returns a new unique id for an alarm that is not saved yet.
  Future<String> newId();
}
