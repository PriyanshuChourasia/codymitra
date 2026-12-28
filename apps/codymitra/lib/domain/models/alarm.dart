import 'package:flutter/material.dart';

/// An alarm at a local time, once or on chosen weekdays.
class Alarm {
  const Alarm({
    required this.id,
    required this.time,
    this.label = '',
    this.weekdays = const {},
    this.enabled = true,
  });

  final String id;
  final TimeOfDay time;
  final String label;

  /// From [DateTime.monday] to [DateTime.sunday]. Empty means it rings once.
  final Set<int> weekdays;
  final bool enabled;

  Alarm copyWith({bool? enabled}) => Alarm(
    id: id,
    time: time,
    label: label,
    weekdays: weekdays,
    enabled: enabled ?? this.enabled,
  );
}
