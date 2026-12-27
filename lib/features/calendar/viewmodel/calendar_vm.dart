import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:alarm/alarm.dart' as alarm_pkg;
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/core/alarm_service.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';
import 'alarm_schedule.dart';

export 'alarm_schedule.dart' show CalendarAlarm, PlannedAlarm, planCalendarAlarms, hasAlarms;

/// Hands one alarm to the OS scheduler. Returns true when the OS accepted it.
typedef ScheduleCalendarAlarm = Future<bool> Function({
  required int id,
  required DateTime dateTime,
  required String title,
  required String body,
});

/// Cancels one scheduled alarm by id.
typedef CancelCalendarAlarm = Future<void> Function(int id);

Future<bool> _defaultScheduleCalendarAlarm({
  required int id,
  required DateTime dateTime,
  required String title,
  required String body,
}) {
  return alarm_pkg.Alarm.set(
    alarmSettings: alarm_pkg.AlarmSettings(
      id: id,
      dateTime: dateTime,
      // null => the device's default alarm sound (user's own sound).
      assetAudioPath: null,
      loopAudio: false,
      vibrate: true,
      warningNotificationOnKill: true,
      androidFullScreenIntent: false,
      volumeSettings: const alarm_pkg.VolumeSettings.fixed(volume: 0.7),
      notificationSettings: alarm_pkg.NotificationSettings(
        title: '⛵ $title',
        body: '⏰ $body',
        stopButton: 'Entendido',
      ),
    ),
  );
}

Future<void> _defaultCancelCalendarAlarm(int id) => alarm_pkg.Alarm.stop(id);

class CalendarState {
  final List<Activity> activities;
  final DateTime selectedDay;
  final DateTime focusedMonth;
  final bool isLoading;
  final UserProfile? userProfile;
  final String? errorMessage;

  CalendarState({
    required this.activities,
    required this.selectedDay,
    required this.focusedMonth,
    required this.isLoading,
    this.userProfile,
    this.errorMessage,
  });

  factory CalendarState.initial() {
    final now = DateTime.now();
    return CalendarState(
      activities: [],
      selectedDay: DateTime(now.year, now.month, now.day),
      focusedMonth: DateTime(now.year, now.month, 1),
      isLoading: true,
      userProfile: null,
    );
  }

  CalendarState copyWith({
    List<Activity>? activities,
    DateTime? selectedDay,
    DateTime? focusedMonth,
    bool? isLoading,
    UserProfile? userProfile,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CalendarState(
      activities: activities ?? this.activities,
      selectedDay: selectedDay ?? this.selectedDay,
      focusedMonth: focusedMonth ?? this.focusedMonth,
      isLoading: isLoading ?? this.isLoading,
      userProfile: userProfile ?? this.userProfile,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CalendarVm extends AsyncNotifier<CalendarState> {
  /// Seam for tests: replace with a fake to assert scheduling without the
  /// native alarm plugin.
  ScheduleCalendarAlarm scheduleCalendarAlarm = _defaultScheduleCalendarAlarm;

  /// Seam for tests: replace with a fake to assert cancellation.
  CancelCalendarAlarm cancelCalendarAlarm = _defaultCancelCalendarAlarm;

  @override
  FutureOr<CalendarState> build() async {
    return _fetchData(state.value?.selectedDay ?? DateTime.now(), state.value?.focusedMonth ?? DateTime.now());
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final currentSelected = state.value?.selectedDay ?? DateTime.now();
    final currentMonth = state.value?.focusedMonth ?? DateTime.now();
    state = await AsyncValue.guard(() => _fetchData(currentSelected, currentMonth));
  }

  Future<CalendarState> _fetchData(DateTime selected, DateTime month) async {
    final db = ref.read(dbProvider);
    final activities = await db.activityDao.getActivities();
    final user = await db.userProfileDao.getUserProfile();

    // Sort by time ascending
    activities.sort((a, b) => a.activityTime.compareTo(b.activityTime));

    final cleanSelected = DateTime(selected.year, selected.month, selected.day);
    final cleanMonth = DateTime(month.year, month.month, 1);

    return CalendarState(
      activities: activities,
      selectedDay: cleanSelected,
      focusedMonth: cleanMonth,
      isLoading: false,
      userProfile: user,
    );
  }

  void selectDay(DateTime day) {
    if (state.value == null) return;
    final cleanDay = DateTime(day.year, day.month, day.day);
    state = AsyncValue.data(state.value!.copyWith(selectedDay: cleanDay));
  }

  void changeMonth(DateTime month) {
    if (state.value == null) return;
    final cleanMonth = DateTime(month.year, month.month, 1);
    state = AsyncValue.data(state.value!.copyWith(focusedMonth: cleanMonth));
  }

  /// Records a business/validation error WITHOUT destroying the loaded
  /// list: the previous [CalendarState] data is preserved and only
  /// [CalendarState.errorMessage] is set. Screens show it with a snackbar.
  /// [AsyncValue.error] is reserved for catastrophic initial-load failures.
  void _setError(String message) {
    final current = state.value;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(errorMessage: message));
  }

  /// Clears the last business error, keeping all loaded data intact.
  void clearError() {
    final current = state.value;
    if (current == null || current.errorMessage == null) return;
    state = AsyncValue.data(current.copyWith(clearErrorMessage: true));
  }

  Future<bool> addActivity({
    required String title,
    required DateTime time,
    String? description,
    String? location,
    int? color,
    String? icon,
    String? alarmsJson,
  }) async {
    if (title.trim().isEmpty) {
      _setError('El título de la actividad no puede estar vacío.');
      return false;
    }

    try {
      final db = ref.read(dbProvider);
      final id = await db.activityDao.insertActivity(
        ActivitiesCompanion.insert(
          title: title.trim(),
          description: Value(description),
          activityTime: time,
          location: Value(location),
          color: Value(color),
          icon: Value(icon),
          alarmsJson: Value(alarmsJson),
        ),
      );
      await _scheduleAlarmsForActivity(id, title.trim(), time, alarmsJson);
      await refresh();
      return true;
    } catch (e) {
      _setError('Error al guardar la actividad: $e');
      return false;
    }
  }

  Future<bool> updateActivity({
    required int id,
    required String title,
    required DateTime time,
    String? description,
    String? location,
    int? color,
    String? icon,
    bool? isCompleted,
    String? alarmsJson,
  }) async {
    if (title.trim().isEmpty) {
      _setError('El título de la actividad no puede estar vacío.');
      return false;
    }

    try {
      final db = ref.read(dbProvider);
      await _cancelAlarmsForActivity(id);

      final entry = Activity(
        id: id,
        title: title.trim(),
        activityTime: time,
        description: description,
        location: location,
        color: color,
        icon: icon,
        isCompleted: isCompleted ?? false,
        alarmsJson: alarmsJson,
      );

      await (db.update(db.activities)..where((t) => t.id.equals(id))).write(entry);
      
      if (!(isCompleted ?? false)) {
        await _scheduleAlarmsForActivity(id, title.trim(), time, alarmsJson);
      } else {
        await _maybeAwardActivityCompletion(id);
      }

      await refresh();
      return true;
    } catch (e) {
      _setError('Error al actualizar la actividad: $e');
      return false;
    }
  }

  Future<bool> toggleActivityCompletion(int id, bool currentStatus) async {
    try {
      final db = ref.read(dbProvider);
      final newStatus = !currentStatus;
      await (db.update(db.activities)..where((t) => t.id.equals(id)))
          .write(ActivitiesCompanion(isCompleted: Value(newStatus)));
      
      if (newStatus) {
        await _cancelAlarmsForActivity(id);
        await _maybeAwardActivityCompletion(id);
      } else {
        final query = db.select(db.activities)..where((t) => t.id.equals(id));
        final activity = await query.getSingleOrNull();
        if (activity != null) {
          await _scheduleAlarmsForActivity(id, activity.title, activity.activityTime, activity.alarmsJson);
        }
      }
      await refresh();
      return true;
    } catch (e) {
      _setError('Error al cambiar el estado de la actividad: $e');
      return false;
    }
  }

  Future<void> _maybeAwardActivityCompletion(int id) async {
    try {
      final db = ref.read(dbProvider);
      final sourceKey = 'activity:$id';
      if (await db.creditEntryDao.hasSourceKey(sourceKey)) return;

      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final todayEntries = await db.creditEntryDao.entriesSince(startOfDay);
      final rewardedToday = todayEntries
          .where((entry) =>
              entry.sourceKey.startsWith('activity:') && entry.amount > 0)
          .length;
      if (rewardedToday >= maxActivitiesPerDay) return;

      final ev = await ref.read(rewardsServiceProvider).award(
            amount: creditsForActivity,
            reason: 'Actividad completada',
            sourceKey: sourceKey,
          );
      if (ev != null && ref.mounted) {
        ref.read(rewardFeedProvider.notifier).state = ev;
      }
    } catch (_) {
      // Los créditos son un extra: nunca rompen la actividad.
    }
  }

  Future<bool> deleteActivity(int id) async {
    try {
      final db = ref.read(dbProvider);
      await _cancelAlarmsForActivity(id);
      await (db.delete(db.activities)..where((t) => t.id.equals(id))).go();
      await refresh();
      return true;
    } catch (e) {
      _setError('Error al eliminar la actividad: $e');
      return false;
    }
  }

  bool _startupResyncDone = false;

  /// Re-schedules every pending future calendar alarm plus the clock alarms
  /// managed by [AlarmService]. Idempotent: safe to call once at startup
  /// (a second call in the same process is a no-op) and `Alarm.set` with an
  /// already-used id replaces the previous alarm.
  ///
  /// Returns the number of calendar alarms handed to the OS scheduler.
  /// Individual OS failures are logged with `debugPrint` and do not throw.
  Future<int> rescheduleOnStartup() async {
    if (_startupResyncDone) return 0;
    _startupResyncDone = true;

    int planned = 0;
    try {
      final db = ref.read(dbProvider);
      final activities = await db.activityDao.getActivities();
      final now = DateTime.now();
      for (final activity in activities) {
        if (activity.isCompleted) continue;
        if (!activity.activityTime.isAfter(now)) continue;
        planned += await _scheduleAlarmsForActivity(
          activity.id,
          activity.title,
          activity.activityTime,
          activity.alarmsJson,
        );
      }
    } catch (e) {
      debugPrint('[CalendarVm] rescheduleOnStartup (calendar) failed: $e');
    }

    try {
      await ref.read(alarmServiceProvider).rescheduleAll();
    } catch (e) {
      debugPrint('[CalendarVm] rescheduleOnStartup (clock alarms) failed: $e');
    }
    return planned;
  }

  Future<void> _cancelAlarmsForActivity(int activityId) async {
    for (int i = 0; i < 10; i++) {
      try {
        await cancelCalendarAlarm(activityId * 10 + i);
      } catch (e) {
        debugPrint('[CalendarVm] cancel alarm ${activityId * 10 + i} failed: $e');
      }
    }
  }

  /// Hands every future-dated alarm to the OS scheduler.
  ///
  /// Returns how many alarms were handed over. Alarms in the past are
  /// skipped silently (see [planCalendarAlarms]); OS failures are logged
  /// and do not throw, so a DB write is never reported as failed because
  /// of the scheduler — but it is never reported as silent success either.
  Future<int> _scheduleAlarmsForActivity(
    int activityId,
    String title,
    DateTime activityTime,
    String? alarmsJson,
  ) async {
    final planned = planCalendarAlarms(
      activityId: activityId,
      title: title,
      activityTime: activityTime,
      alarmsJson: alarmsJson,
      now: DateTime.now(),
    );
    int scheduled = 0;
    for (final item in planned) {
      try {
        final ok = await scheduleCalendarAlarm(
          id: item.id,
          dateTime: item.dateTime,
          title: title,
          body: item.body,
        );
        if (ok) {
          scheduled++;
        } else {
          debugPrint('[CalendarVm] Alarm.set returned false for id ${item.id}');
        }
      } catch (e) {
        debugPrint('[CalendarVm] schedule alarm ${item.id} failed: $e');
      }
    }
    if (planned.length != scheduled) {
      debugPrint(
        '[CalendarVm] activity $activityId: ${planned.length} planned, $scheduled scheduled',
      );
    }
    return scheduled;
  }
}

final calendarVmProvider = AsyncNotifierProvider<CalendarVm, CalendarState>(() {
  return CalendarVm();
});
