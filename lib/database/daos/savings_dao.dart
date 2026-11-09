import 'package:drift/drift.dart';
import '../database.dart';

part 'savings_dao.g.dart';

@DriftAccessor(tables: [SavingsGoals, SavingsAllocations])
class SavingsDao extends DatabaseAccessor<AppDatabase> with _$SavingsDaoMixin {
  SavingsDao(super.db);

  AppDatabase get db => attachedDatabase;

  Future<void> createAllocationAndUpdateBalances(
    SavingsAllocationsCompanion entry,
  ) {
    return transaction(() async {
      final amount = entry.amount.value;
      final isCard = entry.sourceBalanceType.value == 'card';

      final currentBalance = await db.balanceDao.getBalances();
      final availableBalance = isCard
          ? currentBalance.cardBalance
          : currentBalance.cashBalance;

      if (amount > availableBalance) {
        throw StateError('Insufficient balance for savings allocation');
      }

      // Deduct from balance
      final updatedBalance = currentBalance.copyWith(
        cardBalance: isCard
            ? currentBalance.cardBalance - amount
            : currentBalance.cardBalance,
        cashBalance: !isCard
            ? currentBalance.cashBalance - amount
            : currentBalance.cashBalance,
      );
      await db.balanceDao.updateBalances(updatedBalance);

      // Update goal's saved_amount
      final goalId = entry.goalId.value;
      final goal = await (select(
        savingsGoals,
      )..where((t) => t.id.equals(goalId))).getSingle();
      final updatedGoal = goal.copyWith(savedAmount: goal.savedAmount + amount);
      await update(savingsGoals).replace(updatedGoal);

      // Insert allocation
      await into(savingsAllocations).insert(entry);
    });
  }

  Future<int> createGoal(SavingsGoalsCompanion entry) =>
      into(savingsGoals).insert(entry);
  Future<List<SavingsGoal>> getGoals() => select(savingsGoals).get();
  Future<List<SavingsAllocation>> getAllocations() =>
      select(savingsAllocations).get();

  Future<void> deleteGoal(int goalId) {
    return transaction(() async {
      final goal = await (select(savingsGoals)
            ..where((t) => t.id.equals(goalId)))
          .getSingleOrNull();

      if (goal != null) {
        // Find all allocations for this goal to refund the balances
        final allocations = await (select(savingsAllocations)
              ..where((t) => t.goalId.equals(goalId)))
            .get();

        double cardRefund = 0.0;
        double cashRefund = 0.0;
        for (var alloc in allocations) {
          if (alloc.sourceBalanceType == 'card') {
            cardRefund += alloc.amount;
          } else {
            cashRefund += alloc.amount;
          }
        }

        if (cardRefund > 0 || cashRefund > 0) {
          final currentBalance = await db.balanceDao.getBalances();
          final updatedBalance = currentBalance.copyWith(
            cardBalance: currentBalance.cardBalance + cardRefund,
            cashBalance: currentBalance.cashBalance + cashRefund,
          );
          await db.balanceDao.updateBalances(updatedBalance);
        }
      }

      // Delete allocations
      await (delete(savingsAllocations)..where((t) => t.goalId.equals(goalId))).go();

      // Delete the goal itself
      await (delete(savingsGoals)..where((t) => t.id.equals(goalId))).go();
    });
  }
}
