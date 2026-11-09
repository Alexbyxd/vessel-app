import 'package:alarm/alarm.dart' as alarm_pkg;
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/database/daos/alarm_dao.dart';
import 'package:drift/drift.dart';

abstract class IAlarmService {
  Future<void> scheduleAlarm(Alarm alarm);
  Future<void> cancelAlarm(int alarmId);
  Future<void> rescheduleAll();
}

class AlarmService implements IAlarmService {
  final AlarmDao _alarmDao;

  AlarmService(this._alarmDao);

  @override
  Future<void> scheduleAlarm(Alarm alarm) async {
    final dateTime = _calculateNextDateTime(alarm.hour, alarm.minute, alarm.repeatDays);
    
    final sound = (alarm.soundAsset == null || alarm.soundAsset!.isEmpty)
        // null => the device's default alarm sound (user's own sound).
        ? null
        : alarm.soundAsset;
    final alarmSettings = alarm_pkg.AlarmSettings(
      id: alarm.id,
      dateTime: dateTime,
      assetAudioPath: sound,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: true,
      androidFullScreenIntent: true,
      volumeSettings: const alarm_pkg.VolumeSettings.fixed(
        volume: 0.8,
        volumeEnforced: true,
      ),
      notificationSettings: const alarm_pkg.NotificationSettings(
        title: '⚓ ¡Hora de zarpar!',
        body: 'Tu alarma náutica de Sam está sonando.',
        stopButton: 'Detener',
      ),
    );

    await alarm_pkg.Alarm.set(alarmSettings: alarmSettings);
    
    // Update the alarm in database with isActive = true and plugin ID
    await _alarmDao.updateAlarm(
      alarm.copyWith(
        isActive: true,
        alarmPluginId: Value(alarm.id),
      ),
    );
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    await alarm_pkg.Alarm.stop(alarmId);
    final alarm = await _alarmDao.getAlarmById(alarmId);
    if (alarm != null) {
      await _alarmDao.updateAlarm(
        alarm.copyWith(
          isActive: false,
          alarmPluginId: const Value(null),
        ),
      );
    }
  }

  @override
  Future<void> rescheduleAll() async {
    final alarms = await _alarmDao.getAllAlarms();
    for (final alarm in alarms) {
      if (alarm.isActive) {
        await scheduleAlarm(alarm);
      } else {
        await alarm_pkg.Alarm.stop(alarm.id);
      }
    }
  }

  DateTime _calculateNextDateTime(int hour, int minute, String repeatDays) {
    final now = DateTime.now();
    
    if (repeatDays.isEmpty) {
      var scheduled = DateTime(now.year, now.month, now.day, hour, minute);
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      return scheduled;
    } else {
      final targetWeekdays = repeatDays.split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .toList();
          
      if (targetWeekdays.isEmpty) {
        var scheduled = DateTime(now.year, now.month, now.day, hour, minute);
        if (scheduled.isBefore(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }
        return scheduled;
      }
      
      DateTime? nextScheduled;
      for (int i = 0; i < 7; i++) {
        final checkDate = now.add(Duration(days: i));
        if (targetWeekdays.contains(checkDate.weekday)) {
          final scheduled = DateTime(checkDate.year, checkDate.month, checkDate.day, hour, minute);
          if (scheduled.isAfter(now)) {
            nextScheduled = scheduled;
            break;
          }
        }
      }
      
      if (nextScheduled == null) {
        for (int i = 7; i < 14; i++) {
          final checkDate = now.add(Duration(days: i));
          if (targetWeekdays.contains(checkDate.weekday)) {
            nextScheduled = DateTime(checkDate.year, checkDate.month, checkDate.day, hour, minute);
            break;
          }
        }
      }
      
      return nextScheduled ?? now.add(const Duration(days: 1));
    }
  }
}
