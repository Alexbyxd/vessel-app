import 'package:drift/drift.dart';
import '../database.dart';

part 'balance_dao.g.dart';

@DriftAccessor(tables: [Balances])
class BalanceDao extends DatabaseAccessor<AppDatabase> with _$BalanceDaoMixin {
  BalanceDao(super.db);

  Future<Balance> getBalances() async {
    final record = await (select(
      balances,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    if (record == null) {
      final newId = await into(balances).insert(
        BalancesCompanion.insert(
          id: const Value(1),
          cashBalance: const Value(0.0),
          cardBalance: const Value(0.0),
          stormLimit: const Value(1000.0),
        ),
      );
      return Balance(id: newId, cashBalance: 0.0, cardBalance: 0.0, stormLimit: 1000.0);
    }
    if (record.stormLimit == null) {
      final updated = record.copyWith(stormLimit: const Value(1000.0));
      await updateBalances(updated);
      return updated;
    }
    return record;
  }

  Future<bool> updateBalances(Balance entry) async {
    if (entry.id != 1) {
      throw ArgumentError('Balance id must be 1 (singleton constraint)');
    }
    final existing = await (select(balances)..where((t) => t.id.equals(1))).getSingleOrNull();
    if (existing == null) {
      await into(balances).insert(
        BalancesCompanion.insert(
          id: const Value(1),
          cashBalance: Value(entry.cashBalance),
          cardBalance: Value(entry.cardBalance),
          stormLimit: Value(entry.stormLimit),
        ),
      );
      return true;
    }
    return update(balances).replace(entry);
  }
}
