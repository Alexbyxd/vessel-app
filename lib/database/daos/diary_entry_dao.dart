import 'package:drift/drift.dart';
import '../database.dart';

part 'diary_entry_dao.g.dart';

@DriftAccessor(tables: [DiaryEntries])
class DiaryEntryDao extends DatabaseAccessor<AppDatabase>
    with _$DiaryEntryDaoMixin {
  DiaryEntryDao(super.db);

  Future<int> insertDiaryEntry(DiaryEntriesCompanion entry) =>
      into(diaryEntries).insert(entry);
  Future<List<DiaryEntry>> getDiaryEntries() => select(diaryEntries).get();

  /// T5: lectura filtrada en SQL (sin cambios de schema).
  Future<List<DiaryEntry>> getEntriesBetween(DateTime start, DateTime end) {
    return (select(diaryEntries)
          ..where((t) => t.date.isBiggerOrEqualValue(start.toIso8601String()))
          ..where((t) => t.date.isSmallerOrEqualValue(end.toIso8601String()))
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
  }

  /// T5: última entrada sin traer la tabla completa.
  Future<DiaryEntry?> getLatestEntry() {
    return (select(diaryEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.date)])
          ..limit(1))
        .getSingleOrNull();
  }
}
