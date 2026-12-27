import 'package:drift/drift.dart';
import '../database.dart';

part 'credit_entry_dao.g.dart';

@DriftAccessor(tables: [CreditEntries])
class CreditEntryDao extends DatabaseAccessor<AppDatabase>
    with _$CreditEntryDaoMixin {
  CreditEntryDao(super.db);

  Future<int> insertEntry(CreditEntriesCompanion entry) =>
      into(creditEntries).insert(entry);

  /// Suma de todos los movimientos; 0 si el libro está vacío.
  Future<int> balance() async {
    final sum = creditEntries.amount.sum();
    final query = selectOnly(creditEntries)..addColumns([sum]);
    final row = await query.getSingle();
    return row.read(sum) ?? 0;
  }

  /// Movimientos ordenados del más reciente al más antiguo.
  Future<List<CreditEntry>> allEntries() {
    return (select(creditEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<bool> hasSourceKey(String sourceKey) async {
    final rows = await (select(creditEntries)
          ..where((t) => t.sourceKey.equals(sourceKey))
          ..limit(1))
        .get();
    return rows.isNotEmpty;
  }

  Future<List<CreditEntry>> entriesSince(DateTime since) {
    return (select(creditEntries)
          ..where((t) =>
              t.createdAt.isBiggerOrEqualValue(since.toIso8601String()))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }
}
