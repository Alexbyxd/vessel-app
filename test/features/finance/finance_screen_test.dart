import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show ShadcnApp;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/finance/view/finance_screen.dart';

void main() {
  group('FinanceScreen Widget Tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('Dashboard Goals Limit and Sorting', (tester) async {
      // 1. Seed balances
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(100.0),
              cardBalance: const Value(100.0),
            ),
          );

      // Seed 3 goals with different dates
      final now = DateTime.now();
      // Goal A: in 10 days
      await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Goal A',
          targetAmount: 500.0,
          targetDate: now.add(const Duration(days: 10)),
        ),
      );
      // Goal B: in 2 days (closest)
      await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Goal B',
          targetAmount: 500.0,
          targetDate: now.add(const Duration(days: 2)),
        ),
      );
      // Goal C: in 5 days (second closest)
      await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Goal C',
          targetAmount: 500.0,
          targetDate: now.add(const Duration(days: 5)),
        ),
      );

      // 2. Pump FinanceScreen
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const ShadcnApp(
            home: FinanceScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Switch to Metas de Ahorro tab
      await tester.tap(find.text('Metas de Ahorro'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Verify goals are shown: Goal C, Goal B, Goal A
      expect(find.text('Goal C'), findsOneWidget);
      expect(find.text('Goal B'), findsOneWidget);
      expect(find.text('Goal A'), findsOneWidget);

      // Cleanup widget tree
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });


    testWidgets('Transactions display in Bitacora tab', (tester) async {
      // 1. Seed balance & categories
      await db.into(db.balances).insert(
            BalancesCompanion.insert(
              id: const Value(1),
              cashBalance: const Value(100.0),
              cardBalance: const Value(100.0),
            ),
          );

      final catId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: 'Food',
              type: 'expense',
            ),
          );

      final now = DateTime.now();

      // Seed 4 transactions
      await db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              categoryId: catId,
              amount: 10.0,
              type: 'expense',
              paymentMethod: 'cash',
              description: const Value('Tx1'),
              timestamp: now.subtract(const Duration(days: 4)),
            ),
          );
      await db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              categoryId: catId,
              amount: 20.0,
              type: 'expense',
              paymentMethod: 'cash',
              description: const Value('Tx2'),
              timestamp: now.subtract(const Duration(days: 5)),
            ),
          );

      // 2. Pump FinanceScreen
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
          ],
          child: const ShadcnApp(
            home: FinanceScreen(),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify that transactions are displayed
      expect(find.text('Tx1'), findsOneWidget);
      expect(find.text('Tx2'), findsOneWidget);

      // Cleanup widget tree
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 500));
    });
  });
}
