import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/dashboard/viewmodel/dashboard_vm.dart';

DateTime _mondayOf(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

Future<int> _insertCategory(AppDatabase db) {
  return db.into(db.categories).insert(
        CategoriesCompanion.insert(
          name: 'Comida',
          type: 'expense',
        ),
      );
}

Future<void> _insertTransaction(
  AppDatabase db, {
  required int categoryId,
  required double amount,
  required String type,
  required String paymentMethod,
  required DateTime timestamp,
}) {
  return db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          categoryId: categoryId,
          amount: amount,
          type: type,
          paymentMethod: paymentMethod,
          timestamp: timestamp,
        ),
      );
}

Future<void> _insertDiaryEntry(
  AppDatabase db, {
  required String mood,
  required DateTime date,
}) {
  return db.into(db.diaryEntries).insert(
        DiaryEntriesCompanion.insert(
          title: 'Día',
          content: 'Contenido',
          mood: mood,
          date: date,
        ),
      );
}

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

  group('DashboardVm Inicio series (Faro Pastel)', () {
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

    test('weekSpending maps current-week expenses Lun..Dom only', () async {
      final categoryId = await _insertCategory(db);
      final monday = _mondayOf(DateTime.now());

      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 20,
        type: 'expense',
        paymentMethod: 'cash',
        timestamp: monday.add(const Duration(hours: 10)),
      );
      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 30,
        type: 'expense',
        paymentMethod: 'card',
        timestamp: monday.add(const Duration(days: 4, hours: 12)),
      );
      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 15,
        type: 'expense',
        paymentMethod: 'cash',
        timestamp: monday.add(const Duration(days: 6, hours: 20)),
      );
      // Income is ignored by spending series.
      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 100,
        type: 'income',
        paymentMethod: 'cash',
        timestamp: monday.add(const Duration(days: 1, hours: 9)),
      );
      // Previous week (Sunday 23:59) is excluded from weekSpending.
      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 50,
        type: 'expense',
        paymentMethod: 'card',
        timestamp: monday.subtract(const Duration(minutes: 1)),
      );

      final state = await container.read(dashboardVmProvider.future);

      expect(state.weekSpending, hasLength(7));
      expect(state.weekSpending[0], equals(20)); // lunes
      expect(state.weekSpending[1], equals(0)); // martes
      expect(state.weekSpending[4], equals(30)); // viernes
      expect(state.weekSpending[6], equals(15)); // domingo
      expect(state.weekTotal, equals(65));
      expect(state.weekPreviousTotal, equals(50));
      expect(state.weekDelta, equals(15));
    });

    test('monthSpendingByWeek buckets current month into 5 weeks', () async {
      final categoryId = await _insertCategory(db);
      final now = DateTime.now();
      final lastDay = DateTime(now.year, now.month + 1, 0).day;
      const bucketDays = <int>[1, 8, 15, 22, 29];
      const amounts = <double>[10, 20, 30, 40, 50];
      final expected = List<double>.filled(5, 0);

      for (var i = 0; i < bucketDays.length; i++) {
        final day = bucketDays[i];
        if (day > lastDay) continue;
        await _insertTransaction(
          db,
          categoryId: categoryId,
          amount: amounts[i],
          type: 'expense',
          paymentMethod: 'cash',
          timestamp: DateTime(now.year, now.month, day, 12),
        );
        expected[((day - 1) ~/ 7).clamp(0, 4)] += amounts[i];
      }

      final state = await container.read(dashboardVmProvider.future);

      expect(state.monthSpendingByWeek, hasLength(5));
      for (var i = 0; i < 5; i++) {
        expect(state.monthSpendingByWeek[i], closeTo(expected[i], 1e-9));
      }
      expect(
        state.monthTotal,
        closeTo(expected.fold<double>(0, (sum, value) => sum + value), 1e-9),
      );
    });

    test('week shares stay zero when there are no expenses', () async {
      final state = await container.read(dashboardVmProvider.future);

      expect(state.weekCashShare, equals(0));
      expect(state.weekCardShare, equals(0));
      expect(state.weekCashShare + state.weekCardShare, equals(0));
    });

    test('week shares split cash and card and add up to one', () async {
      final categoryId = await _insertCategory(db);
      final monday = _mondayOf(DateTime.now());

      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 60,
        type: 'expense',
        paymentMethod: 'cash',
        timestamp: monday.add(const Duration(days: 1, hours: 10)),
      );
      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 40,
        type: 'expense',
        paymentMethod: 'card',
        timestamp: monday.add(const Duration(days: 2, hours: 10)),
      );

      final state = await container.read(dashboardVmProvider.future);

      expect(state.weekCashShare, closeTo(0.6, 1e-9));
      expect(state.weekCardShare, closeTo(0.4, 1e-9));
      expect(state.weekCashShare + state.weekCardShare, closeTo(1.0, 1e-9));
    });

    test('weekMoods keeps the latest diary mood per day Lun..Dom', () async {
      final monday = _mondayOf(DateTime.now());

      await _insertDiaryEntry(
        db,
        mood: 'calm',
        date: monday.add(const Duration(hours: 8)),
      );
      await _insertDiaryEntry(
        db,
        mood: 'neutral',
        date: monday.add(const Duration(days: 2, hours: 8)),
      );
      await _insertDiaryEntry(
        db,
        mood: 'happy',
        date: monday.add(const Duration(days: 2, hours: 20)),
      );
      // Previous week's Sunday must not leak into this week's strip.
      await _insertDiaryEntry(
        db,
        mood: 'stressed',
        date: monday.subtract(const Duration(days: 1)),
      );

      final state = await container.read(dashboardVmProvider.future);

      expect(state.weekMoods, hasLength(7));
      expect(state.weekMoods[0], equals('calm'));
      expect(state.weekMoods[1], equals(null));
      expect(state.weekMoods[2], equals('happy'));
      expect(state.weekMoods[6], equals(null));
    });

    test('weekPreviousTotal and monthPreviousTotal read prior periods', () async {
      final categoryId = await _insertCategory(db);
      final now = DateTime.now();
      final monday = _mondayOf(now);

      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 35,
        type: 'expense',
        paymentMethod: 'cash',
        timestamp: monday.subtract(const Duration(days: 3, hours: 2)),
      );
      final previousMonthDay = DateTime(now.year, now.month - 1, 11, 12);
      await _insertTransaction(
        db,
        categoryId: categoryId,
        amount: 45,
        type: 'expense',
        paymentMethod: 'card',
        timestamp: previousMonthDay,
      );

      final state = await container.read(dashboardVmProvider.future);

      expect(state.weekPreviousTotal, closeTo(35, 1e-9));
      expect(state.monthPreviousTotal, closeTo(45, 1e-9));
    });
  });
}
