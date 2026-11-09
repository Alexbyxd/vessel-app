import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/calendar/viewmodel/calendar_vm.dart';

/// Fake OS scheduler: records calls instead of touching the native plugin.
class FakeScheduler {
  final List<ScheduledCall> scheduled = [];
  final List<int> cancelled = [];

  Future<bool> schedule({
    required int id,
    required DateTime dateTime,
    required String title,
    required String body,
  }) async {
    scheduled.add(ScheduledCall(
      id: id,
      dateTime: dateTime,
      title: title,
      body: body,
    ));
    return true;
  }

  Future<void> cancel(int id) async {
    cancelled.add(id);
  }
}

class ScheduledCall {
  final int id;
  final DateTime dateTime;
  final String title;
  final String body;

  ScheduledCall({
    required this.id,
    required this.dateTime,
    required this.title,
    required this.body,
  });
}

String alarmsJsonOf(List<CalendarAlarm> alarms) =>
    jsonEncode(alarms.map((e) => e.toJson()).toList());

void main() {
  group('CalendarVm alarm scheduling (fake OS scheduler)', () {
    late AppDatabase db;
    late ProviderContainer container;
    late FakeScheduler fake;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [dbProvider.overrideWithValue(db)],
      );
      fake = FakeScheduler();
      // Inject before the first build runs so every path uses the fake.
      container.read(calendarVmProvider.notifier)
        ..scheduleCalendarAlarm = fake.schedule
        ..cancelCalendarAlarm = fake.cancel;
      // Let the initial build finish.
      await container.read(calendarVmProvider.future);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('addActivity schedules a future alarm with deterministic id', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final time = DateTime.now().add(const Duration(hours: 2));

      final ok = await notifier.addActivity(
        title: 'Clase',
        time: time,
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      expect(ok, isTrue);
      expect(fake.scheduled, hasLength(1));

      final state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;
      expect(fake.scheduled.first.id, id * 10);
      expect(
        fake.scheduled.first.dateTime,
        time.subtract(const Duration(minutes: 10)),
      );
      expect(fake.scheduled.first.body, 'Clase — 10 minutos antes');
    });

    test('addActivity with only past alarms schedules nothing', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final time = DateTime.now().add(const Duration(minutes: 5));

      final ok = await notifier.addActivity(
        title: 'Ya casi',
        time: time,
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      expect(ok, isTrue); // DB write still succeeds.
      expect(fake.scheduled, isEmpty);

      final state = await container.read(calendarVmProvider.future);
      expect(state.activities, hasLength(1));
    });

    test('updateActivity cancels old slots and schedules the new ones',
        () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final time = DateTime.now().add(const Duration(hours: 2));

      await notifier.addActivity(
        title: 'Clase',
        time: time,
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      var state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;
      fake.scheduled.clear();
      fake.cancelled.clear();

      final ok = await notifier.updateActivity(
        id: id,
        title: 'Clase',
        time: time,
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 30, unit: 'minutes')]),
        isCompleted: false,
      );
      expect(ok, isTrue);
      expect(fake.cancelled, contains(id * 10));
      expect(fake.scheduled, hasLength(1));
      expect(
        fake.scheduled.first.dateTime,
        time.subtract(const Duration(minutes: 30)),
      );
    });

    test('deleteActivity cancels its alarm slots', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final time = DateTime.now().add(const Duration(hours: 2));

      await notifier.addActivity(
        title: 'Clase',
        time: time,
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      var state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;
      fake.cancelled.clear();

      expect(await notifier.deleteActivity(id), isTrue);
      expect(fake.cancelled, contains(id * 10));
    });

    test('completing cancels, reopening reschedules', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      final time = DateTime.now().add(const Duration(hours: 2));

      await notifier.addActivity(
        title: 'Clase',
        time: time,
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      var state = await container.read(calendarVmProvider.future);
      final id = state.activities.first.id;

      await notifier.toggleActivityCompletion(id, false);
      expect(fake.cancelled, contains(id * 10));

      fake.scheduled.clear();
      await notifier.toggleActivityCompletion(id, true);
      expect(fake.scheduled, hasLength(1));
    });

    test('rescheduleOnStartup revives pending alarms and is idempotent',
        () async {
      final notifier = container.read(calendarVmProvider.notifier);

      await notifier.addActivity(
        title: 'Futura',
        time: DateTime.now().add(const Duration(hours: 3)),
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      await notifier.addActivity(
        title: 'Pasada',
        time: DateTime.now().subtract(const Duration(hours: 1)),
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 10, unit: 'minutes')]),
      );
      var state = await container.read(calendarVmProvider.future);
      final doneId =
          state.activities.firstWhere((a) => a.title == 'Futura').id;
      await notifier.toggleActivityCompletion(doneId, false);

      fake.scheduled.clear();
      fake.cancelled.clear();

      // Fresh container => fresh notifier => the once-per-process guard resets.
      final container2 = ProviderContainer(
        overrides: [dbProvider.overrideWithValue(db)],
      );
      final fake2 = FakeScheduler();
      container2.read(calendarVmProvider.notifier)
        ..scheduleCalendarAlarm = fake2.schedule
        ..cancelCalendarAlarm = fake2.cancel;
      await container2.read(calendarVmProvider.future);

      final revived =
          await container2.read(calendarVmProvider.notifier).rescheduleOnStartup();
      // 'Pasada' is in the past and 'Futura' is completed: nothing to revive.
      expect(revived, 0);
      expect(fake2.scheduled, isEmpty);

      // Second call in the same process is a no-op.
      expect(
        await container2.read(calendarVmProvider.notifier).rescheduleOnStartup(),
        0,
      );
      container2.dispose();
    });

    test('rescheduleOnStartup revives a pending future alarm', () async {
      final notifier = container.read(calendarVmProvider.notifier);
      await notifier.addActivity(
        title: 'Pendiente',
        time: DateTime.now().add(const Duration(hours: 4)),
        alarmsJson: alarmsJsonOf([CalendarAlarm(value: 15, unit: 'minutes')]),
      );

      final container2 = ProviderContainer(
        overrides: [dbProvider.overrideWithValue(db)],
      );
      final fake2 = FakeScheduler();
      container2.read(calendarVmProvider.notifier)
        ..scheduleCalendarAlarm = fake2.schedule
        ..cancelCalendarAlarm = fake2.cancel;
      await container2.read(calendarVmProvider.future);

      final revived =
          await container2.read(calendarVmProvider.notifier).rescheduleOnStartup();
      expect(revived, 1);
      expect(fake2.scheduled, hasLength(1));
      expect(fake2.scheduled.first.body, 'Pendiente — 15 minutos antes');
      container2.dispose();
    });
  });
}
