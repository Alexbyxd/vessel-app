import 'package:drift/drift.dart';
import '../database.dart';

part 'activity_dao.g.dart';

@DriftAccessor(tables: [Activities])
class ActivityDao extends DatabaseAccessor<AppDatabase>
    with _$ActivityDaoMixin {
  ActivityDao(super.db);

  Future<int> insertActivity(ActivitiesCompanion entry) =>
      into(activities).insert(entry);
  Future<List<Activity>> getActivities() => select(activities).get();

  /// T5: lectura filtrada en SQL (sin cambios de schema).
  Future<List<Activity>> getActivitiesBetween(DateTime start, DateTime end) {
    return (select(activities)
          ..where((t) => t.activityTime.isBiggerOrEqualValue(start.toIso8601String()))
          ..where((t) => t.activityTime.isSmallerOrEqualValue(end.toIso8601String()))
          ..orderBy([(t) => OrderingTerm.desc(t.activityTime)]))
        .get();
  }
}
