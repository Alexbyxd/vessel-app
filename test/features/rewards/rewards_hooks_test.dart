import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/calendar/viewmodel/calendar_vm.dart';
import 'package:vessel_app/features/diary/viewmodel/diary_vm.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';

String _isoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

void main() {
  group('Rewards hooks en los viewmodels', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [dbProvider.overrideWithValue(db)],
      );
      // Neutraliza el plugin nativo de alarmas en CalendarVm.
      final calendar = container.read(calendarVmProvider.notifier);
      calendar.scheduleCalendarAlarm = ({
        required int id,
        required DateTime dateTime,
        required String title,
        required String body,
      }) async {
        return true;
      };
      calendar.cancelCalendarAlarm = (int id) async {};
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('Diario: addEntry paga 2 créditos una vez por día', () async {
      await container.read(diaryVmProvider.future);
      final vm = container.read(diaryVmProvider.notifier);

      final ok = await vm.addEntry(
        title: 'Primera',
        content: 'Contenido',
        mood: 'calm',
        date: DateTime(2026, 5, 4, 9),
      );
      expect(ok, isTrue);

      var entries = await db.creditEntryDao.allEntries();
      expect(entries, hasLength(1));
      expect(entries.single.sourceKey, 'diary:${_isoDate(DateTime.now())}');
      expect(entries.single.amount, creditsForDiary);
      expect(container.read(rewardFeedProvider)!.amount, creditsForDiary);

      await vm.addEntry(
        title: 'Segunda',
        content: 'Más contenido',
        mood: 'happy',
        date: DateTime(2026, 5, 4, 20),
      );

      entries = await db.creditEntryDao.allEntries();
      expect(entries, hasLength(1));
      expect(await db.creditEntryDao.balance(), creditsForDiary);
    });

    test('Finanzas: addTransaction paga 1 crédito una vez por día', () async {
      await container.read(financeVmProvider.future);
      final balances = await db.balanceDao.getBalances();
      await db.balanceDao.updateBalances(
        balances.copyWith(cashBalance: 100.0),
      );
      final categoryId = await db.categoryDao.insertCategory(
        CategoriesCompanion.insert(name: 'Comida', type: 'expense'),
      );
      final vm = container.read(financeVmProvider.notifier);

      final firstError = await vm.addTransaction(
        categoryId: categoryId,
        amount: 10,
        type: 'expense',
        paymentMethod: 'cash',
      );
      expect(firstError, isNull);

      final key = 'transaction:${_isoDate(DateTime.now())}';
      var entries = await db.creditEntryDao.allEntries();
      expect(entries, hasLength(1));
      expect(entries.single.sourceKey, key);
      expect(entries.single.amount, creditsForTransaction);

      final secondError = await vm.addTransaction(
        categoryId: categoryId,
        amount: 5,
        type: 'expense',
        paymentMethod: 'cash',
      );
      expect(secondError, isNull);

      entries = await db.creditEntryDao.allEntries();
      expect(entries, hasLength(1));
      expect(await db.creditEntryDao.balance(), creditsForTransaction);
    });

    test('Finanzas: meta alcanzada paga 25 créditos una sola vez', () async {
      await container.read(financeVmProvider.future);
      final balances = await db.balanceDao.getBalances();
      await db.balanceDao.updateBalances(
        balances.copyWith(cashBalance: 100.0),
      );
      final goalId = await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Faro nuevo',
          targetAmount: 10,
          targetDate: DateTime(2030, 1, 1),
          savedAmount: const Value(0.0),
        ),
      );
      final vm = container.read(financeVmProvider.notifier);

      expect(
        await vm.allocateSavings(
          goalId: goalId,
          amount: 5,
          sourceBalanceType: 'cash',
        ),
        isNull,
      );
      expect(
        (await db.creditEntryDao.allEntries())
            .where((e) => e.sourceKey == 'goal:$goalId'),
        isEmpty,
      );

      expect(
        await vm.allocateSavings(
          goalId: goalId,
          amount: 5,
          sourceBalanceType: 'cash',
        ),
        isNull,
      );
      var goalEntries = (await db.creditEntryDao.allEntries())
          .where((e) => e.sourceKey == 'goal:$goalId')
          .toList();
      expect(goalEntries, hasLength(1));
      expect(goalEntries.single.amount, creditsForGoal);
      expect(await db.creditEntryDao.balance(), creditsForGoal);

      // Retirar y volver a completar la misma meta no paga de nuevo.
      await vm.withdrawSavings(
        goalId: goalId,
        amount: 5,
        targetBalanceType: 'cash',
      );
      await vm.allocateSavings(
        goalId: goalId,
        amount: 5,
        sourceBalanceType: 'cash',
      );
      goalEntries = (await db.creditEntryDao.allEntries())
          .where((e) => e.sourceKey == 'goal:$goalId')
          .toList();
      expect(goalEntries, hasLength(1));
      expect(await db.creditEntryDao.balance(), creditsForGoal);
    });

    test('Agenda: actividades pagan 1 crédito con tope diario de 8', () async {
      await container.read(calendarVmProvider.future);
      final vm = container.read(calendarVmProvider.notifier);
      final future = DateTime.now().add(const Duration(hours: 3));

      for (var i = 0; i < maxActivitiesPerDay + 1; i++) {
        expect(
          await vm.addActivity(title: 'Actividad $i', time: future),
          isTrue,
        );
      }
      final state = await container.read(calendarVmProvider.future);
      final ids = state.activities.map((a) => a.id).toList();
      expect(ids, hasLength(maxActivitiesPerDay + 1));

      for (final id in ids) {
        expect(await vm.toggleActivityCompletion(id, false), isTrue);
      }

      var entries = await db.creditEntryDao.allEntries();
      final activityEntries = entries
          .where((e) => e.sourceKey.startsWith('activity:'))
          .toList();
      expect(activityEntries, hasLength(maxActivitiesPerDay));
      expect(
        await db.creditEntryDao.balance(),
        maxActivitiesPerDay * creditsForActivity,
      );

      // Reabrir y volver a completar la primera no paga dos veces.
      expect(await vm.toggleActivityCompletion(ids.first, true), isTrue);
      expect(await vm.toggleActivityCompletion(ids.first, false), isTrue);
      entries = await db.creditEntryDao.allEntries();
      expect(
        entries.where((e) => e.sourceKey == 'activity:${ids.first}'),
        hasLength(1),
      );
    });

    test('Agenda: updateActivity con isCompleted paga una sola vez', () async {
      await container.read(calendarVmProvider.future);
      final vm = container.read(calendarVmProvider.notifier);
      final future = DateTime.now().add(const Duration(hours: 5));

      expect(
        await vm.addActivity(title: 'Ya hecha', time: future),
        isTrue,
      );
      final state = await container.read(calendarVmProvider.future);
      final id = state.activities.single.id;

      expect(
        await vm.updateActivity(
          id: id,
          title: 'Ya hecha',
          description: '',
          time: future,
          isCompleted: true,
        ),
        isTrue,
      );
      var entries = await db.creditEntryDao.allEntries()
          .then((all) => all.where((e) => e.sourceKey == 'activity:$id'));
      expect(entries, hasLength(1));
      expect(entries.single.amount, creditsForActivity);

      // Editar de nuevo manteniéndola completada no paga dos veces.
      expect(
        await vm.updateActivity(
          id: id,
          title: 'Ya hecha (editada)',
          description: '',
          time: future,
          isCompleted: true,
        ),
        isTrue,
      );
      entries = await db.creditEntryDao.allEntries()
          .then((all) => all.where((e) => e.sourceKey == 'activity:$id'));
      expect(entries, hasLength(1));
      expect(await db.creditEntryDao.balance(), creditsForActivity);
    });
  });
}
