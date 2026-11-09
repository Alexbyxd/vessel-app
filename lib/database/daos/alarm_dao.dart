import 'package:drift/drift.dart';
import '../database.dart';

part 'alarm_dao.g.dart';

@DriftAccessor(tables: [Alarms])
class AlarmDao extends DatabaseAccessor<AppDatabase> with _$AlarmDaoMixin {
  AlarmDao(super.db);

  Future<List<Alarm>> getAllAlarms() => select(alarms).get();
  Stream<List<Alarm>> watchAllAlarms() => select(alarms).watch();
  Future<Alarm?> getAlarmById(int id) =>
      (select(alarms)..where((t) => t.id.equals(id))).getSingleOrNull();
  Future<int> insertAlarm(AlarmsCompanion entry) => into(alarms).insert(entry);
  Future<bool> updateAlarm(Alarm entry) => update(alarms).replace(entry);
  Future<int> deleteAlarm(int id) =>
      (delete(alarms)..where((t) => t.id.equals(id))).go();
}
