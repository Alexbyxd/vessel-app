import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/features/calendar/viewmodel/alarm_schedule.dart';

void main() {
  group('CalendarAlarm', () {
    test('toDuration covers every unit', () {
      expect(CalendarAlarm(value: 10, unit: 'minutes').toDuration(),
          const Duration(minutes: 10));
      expect(CalendarAlarm(value: 2, unit: 'hours').toDuration(),
          const Duration(hours: 2));
      expect(CalendarAlarm(value: 3, unit: 'days').toDuration(),
          const Duration(days: 3));
      expect(CalendarAlarm(value: 1, unit: 'weeks').toDuration(),
          const Duration(days: 7));
      expect(CalendarAlarm(value: 1, unit: 'months').toDuration(),
          const Duration(days: 30));
      expect(CalendarAlarm(value: 5, unit: 'unknown').toDuration(),
          const Duration(minutes: 5));
    });

    test('label is human readable Spanish', () {
      expect(CalendarAlarm(value: 10, unit: 'minutes').label, '10 minutos antes');
      expect(CalendarAlarm(value: 1, unit: 'hours').label, '1 horas antes');
      expect(CalendarAlarm(value: 2, unit: 'days').label, '2 días antes');
    });

    test('json round trip', () {
      final alarm = CalendarAlarm(value: 15, unit: 'minutes');
      final parsed = CalendarAlarm.fromJson(alarm.toJson());
      expect(parsed.value, 15);
      expect(parsed.unit, 'minutes');
    });
  });

  group('planCalendarAlarms', () {
    final now = DateTime(2026, 9, 22, 10, 0);
    final activityTime = DateTime(2026, 9, 22, 12, 0);

    String jsonOf(List<CalendarAlarm> alarms) =>
        jsonEncode(alarms.map((e) => e.toJson()).toList());

    test('plans one future alarm with deterministic id and body', () {
      final planned = planCalendarAlarms(
        activityId: 7,
        title: 'Clase',
        activityTime: activityTime,
        alarmsJson: jsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
        now: now,
      );
      expect(planned, hasLength(1));
      expect(planned.first.id, 70);
      expect(planned.first.dateTime, DateTime(2026, 9, 22, 11, 50));
      expect(planned.first.body, 'Clase — 10 minutos antes');
    });

    test('skips alarms already in the past', () {
      final planned = planCalendarAlarms(
        activityId: 1,
        title: 'Clase',
        activityTime: DateTime(2026, 9, 22, 10, 5),
        alarmsJson: jsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
        now: now,
      );
      expect(planned, isEmpty);
    });

    test('keeps future ones and drops past ones in a mix', () {
      final planned = planCalendarAlarms(
        activityId: 2,
        title: 'Clase',
        activityTime: activityTime,
        alarmsJson: jsonOf([
          CalendarAlarm(value: 5, unit: 'hours'), // 07:00 -> past, dropped
          CalendarAlarm(value: 30, unit: 'minutes'), // 11:30 -> kept
        ]),
        now: now,
      );
      expect(planned, hasLength(1));
      expect(planned.first.id, 21);
      expect(planned.first.dateTime, DateTime(2026, 9, 22, 11, 30));
    });

    test('caps at 10 alarms per activity', () {
      final alarms =
          List.generate(12, (_) => CalendarAlarm(value: 1, unit: 'minutes'));
      final planned = planCalendarAlarms(
        activityId: 3,
        title: 'Clase',
        activityTime: activityTime,
        alarmsJson: jsonOf(alarms),
        now: now,
      );
      expect(planned, hasLength(10));
      expect(planned.last.id, 39);
    });

    test('empty and malformed payloads plan nothing', () {
      for (final payload in <String?>[null, '', '[]', 'not-json', '{}']) {
        expect(
          planCalendarAlarms(
            activityId: 1,
            title: 'Clase',
            activityTime: activityTime,
            alarmsJson: payload,
            now: now,
          ),
          isEmpty,
          reason: 'payload: $payload',
        );
      }
    });
  });

  group('hasAlarms', () {
    test('false for null, empty, [] and malformed', () {
      expect(hasAlarms(null), isFalse);
      expect(hasAlarms(''), isFalse);
      expect(hasAlarms('[]'), isFalse);
      expect(hasAlarms('nope'), isFalse);
    });

    test('true when at least one reminder exists', () {
      expect(
        hasAlarms(jsonEncode([
          {'value': 10, 'unit': 'minutes'}
        ])),
        isTrue,
      );
    });
  });
}
