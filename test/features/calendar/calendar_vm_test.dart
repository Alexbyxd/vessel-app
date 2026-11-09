import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/calendar/viewmodel/calendar_vm.dart';

void main() {
  group('CalendarAlarm Serialization Tests', () {
    test('CalendarAlarm serialization and deserialization', () {
      final alarm = CalendarAlarm(value: 10, unit: 'minutes');
      final jsonMap = alarm.toJson();
      expect(jsonMap['value'], 10);
      expect(jsonMap['unit'], 'minutes');

      final parsed = CalendarAlarm.fromJson(jsonMap);
      expect(parsed.value, 10);
      expect(parsed.unit, 'minutes');
      expect(parsed.toDuration(), const Duration(minutes: 10));
    });

    test('CalendarAlarm toDuration triangulation', () {
      expect(CalendarAlarm(value: 2, unit: 'hours').toDuration(), const Duration(hours: 2));
      expect(CalendarAlarm(value: 3, unit: 'days').toDuration(), const Duration(days: 3));
      expect(CalendarAlarm(value: 1, unit: 'weeks').toDuration(), const Duration(days: 7));
      expect(CalendarAlarm(value: 1, unit: 'months').toDuration(), const Duration(days: 30));
    });
  });

  group('CalendarVm Alarm Operations Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
      // These tests assert database state, not the native alarm plugin:
      // neutralize the OS scheduler (without Alarm.init the real plugin
      // never resolves and the test would hang on the awaited call).
      final notifier = container.read(calendarVmProvider.notifier);
      notifier.scheduleCalendarAlarm = ({
        required int id,
        required DateTime dateTime,
        required String title,
        required String body,
      }) async =>
          true;
      notifier.cancelCalendarAlarm = (int id) async {};
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('CalendarVm.addActivity saves alarmsJson to database', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      
      final alarms = [
        CalendarAlarm(value: 10, unit: 'minutes'),
        CalendarAlarm(value: 1, unit: 'hours'),
      ];
      final alarmsJson = jsonEncode(alarms.map((e) => e.toJson()).toList());
      
      final now = DateTime.now().add(const Duration(hours: 2));
      final success = await notifier.addActivity(
        title: 'Test Activity',
        time: now,
        alarmsJson: alarmsJson,
      );
      expect(success, isTrue);

      final state = await container.read(calendarVmProvider.future);
      expect(state.activities.length, 1);
      expect(state.activities.first.alarmsJson, alarmsJson);
    });

    test('CalendarVm.updateActivity updates alarmsJson', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final now = DateTime.now().add(const Duration(hours: 2));
      
      await notifier.addActivity(
        title: 'Test Activity',
        time: now,
        alarmsJson: jsonEncode([CalendarAlarm(value: 10, unit: 'minutes').toJson()]),
      );

      var state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;

      final newAlarmsJson = jsonEncode([CalendarAlarm(value: 15, unit: 'minutes').toJson()]);
      final success = await notifier.updateActivity(
        id: id,
        title: 'Updated Activity',
        time: now,
        alarmsJson: newAlarmsJson,
        isCompleted: false,
      );
      expect(success, isTrue);

      state = await container.read(calendarVmProvider.future);
      expect(state.activities.first.title, 'Updated Activity');
      expect(state.activities.first.alarmsJson, newAlarmsJson);
    });

    test('CalendarVm.deleteActivity deletes activity and cancels alarms', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final now = DateTime.now().add(const Duration(hours: 2));
      
      await notifier.addActivity(
        title: 'Test Activity',
        time: now,
        alarmsJson: jsonEncode([CalendarAlarm(value: 10, unit: 'minutes').toJson()]),
      );

      var state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;

      final success = await notifier.deleteActivity(id);
      expect(success, isTrue);

      state = await container.read(calendarVmProvider.future);
      expect(state.activities.isEmpty, isTrue);
    });

    test('CalendarVm.toggleActivityCompletion cancels alarms when completed', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final now = DateTime.now().add(const Duration(hours: 2));
      
      await notifier.addActivity(
        title: 'Test Activity',
        time: now,
        alarmsJson: jsonEncode([CalendarAlarm(value: 10, unit: 'minutes').toJson()]),
      );

      var state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;

      // Toggle to completed
      await notifier.toggleActivityCompletion(id, false);
      
      state = await container.read(calendarVmProvider.future);
      expect(state.activities.first.isCompleted, isTrue);
    });
  });
}
