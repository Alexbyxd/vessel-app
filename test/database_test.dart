import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';

void main() {
  group('Iso8601DateTimeConverter Tests', () {
    const converter = Iso8601DateTimeConverter();

    test('should convert DateTime to ISO8601 String', () {
      final dateTime = DateTime.utc(2026, 6, 21, 12, 0, 0);
      final result = converter.toSql(dateTime);
      expect(result, equals('2026-06-21T12:00:00.000Z'));
    });

    test('should parse ISO8601 String to DateTime', () {
      const isoString = '2026-06-21T12:00:00.000Z';
      final result = converter.fromSql(isoString);
      expect(result, equals(DateTime.utc(2026, 6, 21, 12, 0, 0)));
    });
  });

  group('Database Schema Constraint Tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('UserProfiles constraint: id must be 1', () async {
      // id = 1 should succeed
      await db
          .into(db.userProfiles)
          .insert(
            UserProfilesCompanion.insert(
              id: const Value(1),
              fullName: 'John Doe',
              age: 30,
              birthday: DateTime.utc(1996, 6, 21),
            ),
          );

      // id = 2 should fail due to check constraint CHECK (id = 1)
      expect(
        () => db
            .into(db.userProfiles)
            .insert(
              UserProfilesCompanion.insert(
                id: const Value(2),
                fullName: 'Jane Doe',
                age: 25,
                birthday: DateTime.utc(2001, 1, 1),
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('UserProfiles constraint: age must be non-negative', () async {
      expect(
        () => db
            .into(db.userProfiles)
            .insert(
              UserProfilesCompanion.insert(
                id: const Value(1),
                fullName: 'Baby Doe',
                age: -1,
                birthday: DateTime.utc(2026, 6, 21),
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('FocusSessions constraint: durations must be non-negative', () async {
      expect(
        () => db
            .into(db.focusSessions)
            .insert(
              FocusSessionsCompanion.insert(
                plannedDurationSecs: -5,
                actualDurationSecs: 0,
                restDurationSecs: 0,
                wasCompleted: false,
                timestamp: DateTime.utc(2026, 6, 21),
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('Transactions constraint: amount must be positive', () async {
      final catId = await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              name: 'Food',
              color: const Value(123),
              icon: const Value('food_icon'),
              type: 'expense',
            ),
          );

      expect(
        () => db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                categoryId: catId,
                amount: 0.0,
                type: 'expense',
                paymentMethod: 'cash',
                timestamp: DateTime.utc(2026, 6, 21),
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('DiaryEntries constraint: mood must be valid', () async {
      expect(
        () => db
            .into(db.diaryEntries)
            .insert(
              DiaryEntriesCompanion.insert(
                title: 'My Day',
                content: 'It was okay.',
                mood: 'angry',
                date: DateTime.utc(2026, 6, 21),
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('MonthlyBudgets constraint: limit must be positive', () async {
      expect(
        () => db
            .into(db.monthlyBudgets)
            .insert(
              MonthlyBudgetsCompanion.insert(
                limitAmount: 0.0,
                year: 2026,
                month: 6,
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test(
      'MonthlyBudgets constraint: unique year and month combination',
      () async {
        await db
            .into(db.monthlyBudgets)
            .insert(
              MonthlyBudgetsCompanion.insert(
                limitAmount: 500.0,
                year: 2026,
                month: 6,
              ),
            );

        expect(
          () => db
              .into(db.monthlyBudgets)
              .insert(
                MonthlyBudgetsCompanion.insert(
                  limitAmount: 300.0,
                  year: 2026,
                  month: 6,
                ),
              ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test(
      'SavingsDao transaction: successful allocation updates balances and goal',
      () async {
        // 1. Setup balance
        await db
            .into(db.balances)
            .insert(
              BalancesCompanion.insert(
                id: const Value(1),
                cashBalance: const Value(10.0),
                cardBalance: const Value(100.0),
              ),
            );

        // 2. Setup savings goal
        final goalId = await db.savingsDao.createGoal(
          SavingsGoalsCompanion.insert(
            name: 'New Phone',
            targetAmount: 500.0,
            targetDate: DateTime.utc(2026, 12, 31),
          ),
        );

        // 3. Make a valid allocation of 30.0 from card
        await db.savingsDao.createAllocationAndUpdateBalances(
          SavingsAllocationsCompanion.insert(
            goalId: goalId,
            amount: 30.0,
            sourceBalanceType: 'card',
            timestamp: DateTime.utc(2026, 6, 21),
          ),
        );

        // 4. Verify card balance is reduced
        final balance = await db.balanceDao.getBalances();
        expect(balance.cardBalance, equals(70.0));
        expect(balance.cashBalance, equals(10.0));

        // 5. Verify goal saved amount is updated
        final goals = await db.savingsDao.getGoals();
        expect(goals.first.savedAmount, equals(30.0));

        // 6. Verify allocation record exists
        final allocations = await db.savingsDao.getAllocations();
        expect(allocations.length, equals(1));
        expect(allocations.first.amount, equals(30.0));
      },
    );

    test(
      'SavingsDao transaction: failed allocation (insufficient balance) rolls back changes',
      () async {
        // 1. Setup balance
        await db
            .into(db.balances)
            .insert(
              BalancesCompanion.insert(
                id: const Value(1),
                cashBalance: const Value(10.0),
                cardBalance: const Value(100.0),
              ),
            );

        // 2. Setup savings goal
        final goalId = await db.savingsDao.createGoal(
          SavingsGoalsCompanion.insert(
            name: 'New Phone',
            targetAmount: 500.0,
            targetDate: DateTime.utc(2026, 12, 31),
          ),
        );

        // 3. Attempt invalid allocation of 15.0 from cash (only 10.0 available)
        expect(
          () => db.savingsDao.createAllocationAndUpdateBalances(
            SavingsAllocationsCompanion.insert(
              goalId: goalId,
              amount: 15.0,
              sourceBalanceType: 'cash',
              timestamp: DateTime.utc(2026, 6, 21),
            ),
          ),
          throwsA(isA<StateError>()),
        );

        // 4. Verify balances are unchanged (rolled back)
        final balance = await db.balanceDao.getBalances();
        expect(balance.cashBalance, equals(10.0));
        expect(balance.cardBalance, equals(100.0));

        // 5. Verify goal saved amount is unchanged
        final goals = await db.savingsDao.getGoals();
        expect(goals.first.savedAmount, equals(0.0));

        // 6. Verify no allocation record was created
        final allocations = await db.savingsDao.getAllocations();
        expect(allocations.isEmpty, isTrue);
      },
    );

    test('Schema version 5 migration: activities table has alarms_json column', () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(() => database.close());
      
      final result = await database.customSelect('PRAGMA table_info(activities);').get();
      final columnNames = result.map((row) => row.read<String>('name')).toList();
      expect(columnNames, contains('alarms_json'));
    });
  });
}
