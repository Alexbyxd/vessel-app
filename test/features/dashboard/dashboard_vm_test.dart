import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/dashboard/viewmodel/dashboard_vm.dart';

void main() {
  group('DashboardVm Paz Mental Score Calculation Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('Initial dashboard state values', () async {
      final stateAsync = container.read(dashboardVmProvider);
      expect(stateAsync.isLoading, isTrue);

      final state = await container.read(dashboardVmProvider.future);
      expect(state.isLoading, isFalse);
      expect(state.pazMentalScore, equals(50.0)); // Default values with no data
    });

    test('Calculation with custom budget and sessions matches the new weights', () async {
      // 1. Create a monthly budget of 1000.0
      await db.into(db.monthlyBudgets).insert(
        MonthlyBudgetsCompanion.insert(
          limitAmount: 1000.0,
          year: DateTime.now().year,
          month: DateTime.now().month,
        ),
      );

      // 2. Add an expense transaction of 400.0 (Budget Adherence: 100 * (1 - 400/1000) = 60.0)
      final catId = await db.into(db.categories).insert(
        CategoriesCompanion.insert(
          name: 'Comida',
          color: const Value(123),
          icon: const Value('food_icon'),
          type: 'expense',
        ),
      );
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          categoryId: catId,
          amount: 400.0,
          type: 'expense',
          paymentMethod: 'cash',
          timestamp: DateTime.now(),
        ),
      );

      // 3. Add one completed and one incomplete focus session (Focus score = 50.0)
      await db.into(db.focusSessions).insert(
        FocusSessionsCompanion.insert(
          plannedDurationSecs: 1500,
          actualDurationSecs: 1500,
          restDurationSecs: 300,
          wasCompleted: true,
          timestamp: DateTime.now(),
        ),
      );
      await db.into(db.focusSessions).insert(
        FocusSessionsCompanion.insert(
          plannedDurationSecs: 1500,
          actualDurationSecs: 500,
          restDurationSecs: 0,
          wasCompleted: false,
          timestamp: DateTime.now(),
        ),
      );

      // 4. Diary Entries (Empty, so diaryScore = 50.0 baseline)
      // 5. Activities (Empty, so activityScore = 50.0 baseline)

      // Expected calculation:
      // budgetScore = 60.0
      // focusScore = 50.0
      // diaryScore = 50.0
      // activityScore = 50.0
      // totalScore = (60.0 * 0.5) + (50.0 * 0.1) + (50.0 * 0.2) + (50.0 * 0.2)
      //            = 30.0 + 5.0 + 10.0 + 10.0 = 55.0

      final state = await container.read(dashboardVmProvider.future);
      expect(state.pazMentalScore, equals(55.0));
    });
  });
}
