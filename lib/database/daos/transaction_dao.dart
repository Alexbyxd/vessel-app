import 'package:drift/drift.dart';
import '../database.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  AppDatabase get db => attachedDatabase;

  Future<void> createTransactionAndUpdateBalance(TransactionsCompanion entry) {
    return transaction(() async {
      await into(transactions).insert(entry);
      final currentBalance = await db.balanceDao.getBalances();
      final isCard = entry.paymentMethod.value == 'card';
      final isIncome = entry.type.value == 'income';
      final modifier = isIncome ? entry.amount.value : -entry.amount.value;

      final updatedBalance = currentBalance.copyWith(
        cardBalance: isCard
            ? currentBalance.cardBalance + modifier
            : currentBalance.cardBalance,
        cashBalance: !isCard
            ? currentBalance.cashBalance + modifier
            : currentBalance.cashBalance,
      );
      await db.balanceDao.updateBalances(updatedBalance);
    });
  }

  Future<List<Transaction>> getTransactions() => select(transactions).get();

  /// T5: lectura filtrada en SQL (sin cambios de schema).
  Future<List<Transaction>> getTransactionsBetween(
    DateTime start,
    DateTime end,
  ) {
    return (select(transactions)
          ..where((t) => t.timestamp.isBiggerOrEqualValue(start.toIso8601String()))
          ..where((t) => t.timestamp.isSmallerOrEqualValue(end.toIso8601String()))
          ..orderBy([(t) => OrderingTerm.desc(t.timestamp)]))
        .get();
  }
}
