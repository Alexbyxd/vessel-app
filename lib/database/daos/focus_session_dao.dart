import 'package:drift/drift.dart';
import '../database.dart';

part 'focus_session_dao.g.dart';

@DriftAccessor(tables: [FocusSessions])
class FocusSessionDao extends DatabaseAccessor<AppDatabase>
    with _$FocusSessionDaoMixin {
  FocusSessionDao(super.db);

  Future<int> insertFocusSession(FocusSessionsCompanion entry) =>
      into(focusSessions).insert(entry);
  Future<List<FocusSession>> getFocusSessions() => select(focusSessions).get();

  /// T5: lectura filtrada en SQL (sin cambios de schema).
  Future<List<FocusSession>> getSessionsBetween(DateTime start, DateTime end) {
    return (select(focusSessions)
          ..where((t) => t.timestamp.isBiggerOrEqualValue(start.toIso8601String()))
          ..where((t) => t.timestamp.isSmallerOrEqualValue(end.toIso8601String()))
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
        .get();
  }

  /// T5: última sesión sin traer la tabla completa.
  Future<FocusSession?> getLatestSession() {
    return (select(focusSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
          ..limit(1))
        .getSingleOrNull();
  }
}
