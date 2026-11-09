import 'package:drift/drift.dart';
import '../database.dart';

part 'monthly_budget_dao.g.dart';

@DriftAccessor(tables: [MonthlyBudgets])
class MonthlyBudgetDao extends DatabaseAccessor<AppDatabase>
    with _$MonthlyBudgetDaoMixin {
  MonthlyBudgetDao(super.db);

  AppDatabase get db => attachedDatabase;

  Future<int> insertBudget(MonthlyBudgetsCompanion entry) =>
      into(monthlyBudgets).insert(entry);
  Future<int> upsertBudget(MonthlyBudgetsCompanion entry) =>
      into(monthlyBudgets).insertOnConflictUpdate(entry);
  Future<List<MonthlyBudget>> getBudgets() => select(monthlyBudgets).get();
  Future<MonthlyBudget?> getBudgetFor(int year, int month) {
    return (select(monthlyBudgets)
          ..where((t) => t.year.equals(year) & t.month.equals(month)))
        .getSingleOrNull();
  }

  // REQ-MPB-004 score: ((limit_amount - expenses_total + incomes_total) / limit_amount) * 100
  Future<double> getMentalPeaceScore(int year, int month) async {
    final budget = await getBudgetFor(year, month);
    if (budget == null || budget.limitAmount <= 0) {
      return 0.0;
    }

    // T5: solo transacciones del mes, filtradas en SQL.
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 1).subtract(
      const Duration(seconds: 1),
    );
    final txs = await db.transactionDao.getTransactionsBetween(
      monthStart,
      monthEnd,
    );

    double expensesTotal = 0.0;
    double incomesTotal = 0.0;

    for (final tx in txs) {
      if (tx.type == 'expense') {
        expensesTotal += tx.amount;
      } else if (tx.type == 'income') {
        incomesTotal += tx.amount;
      }
    }

    return ((budget.limitAmount - expensesTotal + incomesTotal) /
            budget.limitAmount) *
        100;
  }
}
