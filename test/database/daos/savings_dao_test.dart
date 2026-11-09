import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';

void main() {
  group('SavingsDao Delete Goal Tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('Deleting active goal should refund saved amount', () async {
      // 1. Setup balances
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(10.0),
              cardBalance: const Value(100.0),
            ),
          );

      // 2. Setup savings goal (target 500, saved 30)
      final goalId = await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'New Phone',
          targetAmount: 500.0,
          targetDate: DateTime.utc(2026, 12, 31),
        ),
      );

      // 3. Make allocation
      await db.savingsDao.createAllocationAndUpdateBalances(
        SavingsAllocationsCompanion.insert(
          goalId: goalId,
          amount: 30.0,
          sourceBalanceType: 'card',
          timestamp: DateTime.utc(2026, 6, 21),
        ),
      );

      // Verify card balance is 70.0 before delete
      var balance = await db.balanceDao.getBalances();
      expect(balance.cardBalance, equals(70.0));

      // 4. Delete the goal (active since savedAmount = 30 < targetAmount = 500)
      await db.savingsDao.deleteGoal(goalId);

      // Verify card balance is refunded to 100.0
      balance = await db.balanceDao.getBalances();
      expect(balance.cardBalance, equals(100.0));

      // Verify goal and allocations are deleted
      final goals = await db.savingsDao.getGoals();
      expect(goals.isEmpty, isTrue);

      final allocations = await db.savingsDao.getAllocations();
      expect(allocations.isEmpty, isTrue);
    });

    test('Deleting completed goal should refund saved amount', () async {
      // 1. Setup balances
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(10.0),
              cardBalance: const Value(100.0),
            ),
          );

      // 2. Setup savings goal (target 30, saved 0 initially)
      final goalId = await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Cheaper Item',
          targetAmount: 30.0,
          targetDate: DateTime.utc(2026, 12, 31),
        ),
      );

      // 3. Make allocation that reaches target (30.0 card)
      await db.savingsDao.createAllocationAndUpdateBalances(
        SavingsAllocationsCompanion.insert(
          goalId: goalId,
          amount: 30.0,
          sourceBalanceType: 'card',
          timestamp: DateTime.utc(2026, 6, 21),
        ),
      );

      // Verify card balance is 70.0 and savedAmount is 30.0
      var balance = await db.balanceDao.getBalances();
      expect(balance.cardBalance, equals(70.0));
      
      final goalsBefore = await db.savingsDao.getGoals();
      expect(goalsBefore.first.savedAmount, equals(30.0));
      expect(goalsBefore.first.savedAmount >= goalsBefore.first.targetAmount, isTrue);

      // 4. Delete the goal (completed!)
      await db.savingsDao.deleteGoal(goalId);

      // Verify card balance is refunded to 100.0
      balance = await db.balanceDao.getBalances();
      expect(balance.cardBalance, equals(100.0));

      // Verify goal and allocations are deleted
      final goals = await db.savingsDao.getGoals();
      expect(goals.isEmpty, isTrue);

      final allocations = await db.savingsDao.getAllocations();
      expect(allocations.isEmpty, isTrue);
    });
  });
}
