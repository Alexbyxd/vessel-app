import 'dart:convert';

/// Alarm offset as stored in `Activity.alarmsJson`.
class CalendarAlarm {
  final int value;
  final String unit; // 'minutes', 'hours', 'days', 'weeks', 'months'

  CalendarAlarm({required this.value, required this.unit});

  Map<String, dynamic> toJson() => {
        'value': value,
        'unit': unit,
      };

  factory CalendarAlarm.fromJson(Map<String, dynamic> json) => CalendarAlarm(
        value: json['value'] as int,
        unit: json['unit'] as String,
      );

  Duration toDuration() {
    switch (unit) {
      case 'minutes':
        return Duration(minutes: value);
      case 'hours':
        return Duration(hours: value);
      case 'days':
        return Duration(days: value);
      case 'weeks':
        return Duration(days: value * 7);
      case 'months':
        return Duration(days: value * 30);
      default:
        return Duration(minutes: value);
    }
  }

  String get label {
    switch (unit) {
      case 'minutes':
        return '$value minutos antes';
      case 'hours':
        return '$value horas antes';
      case 'days':
        return '$value días antes';
      case 'weeks':
        return '$value semanas antes';
      case 'months':
        return '$value meses antes';
      default:
        return '$value antes';
    }
  }
}

/// One alarm the OS scheduler should fire. Pure data, no plugin calls,
// so it is unit-testable without `flutter_test` plugin mocks.
class PlannedAlarm {
  final int id;
  final DateTime dateTime;
  final String title;
  final String body;

  const PlannedAlarm({
    required this.id,
    required this.dateTime,
    required this.title,
    required this.body,
  });
}

/// Computes which alarms must be scheduled for an activity.
///
/// - Returns an empty list for `null`, `''`, `'[]'` or malformed JSON.
/// - Skips offsets that already lie in the past (`alarmTime <= now`).
/// - Caps the result at [maxAlarms] (OS slot budget per activity).
/// - Ids are deterministic: `activityId * 10 + index`, matching the
///   cancellation sweep in [CalendarVm].
List<PlannedAlarm> planCalendarAlarms({
  required int activityId,
  required String title,
  required DateTime activityTime,
  required String? alarmsJson,
  required DateTime now,
  int maxAlarms = 10,
}) {
  if (alarmsJson == null || alarmsJson.isEmpty) return const [];
  try {
    final decoded = jsonDecode(alarmsJson) as List<dynamic>;
    final alarms =
        decoded.map((e) => CalendarAlarm.fromJson(e as Map<String, dynamic>)).toList();
    final planned = <PlannedAlarm>[];
    for (int i = 0; i < alarms.length && i < maxAlarms; i++) {
      final entry = alarms[i];
      final alarmTime = activityTime.subtract(entry.toDuration());
      if (!alarmTime.isAfter(now)) continue;
      planned.add(PlannedAlarm(
        id: activityId * 10 + i,
        dateTime: alarmTime,
        title: title,
        body: '$title — ${entry.label}',
      ));
    }
    return planned;
  } catch (_) {
    return const [];
  }
}

/// Whether an `alarmsJson` value actually holds at least one reminder.
/// Treats `null`, `''`, `'[]'` and malformed JSON as "no alarms".
bool hasAlarms(String? alarmsJson) {
  if (alarmsJson == null || alarmsJson.isEmpty) return false;
  try {
    final decoded = jsonDecode(alarmsJson) as List<dynamic>;
    return decoded.isNotEmpty;
  } catch (_) {
    return false;
  }
}
