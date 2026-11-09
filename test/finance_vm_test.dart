import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';

void main() {
  group('FinanceVm Category Validation Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
      // Wait for build to finish
      await container.read(financeVmProvider.future);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('should return false and set error message when category name is empty', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addCategory(name: '', type: 'expense');
      expect(error, equals('El nombre de la categoría no puede estar vacío.'));
    });

    test('should return false and set error message when category name has only spaces', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addCategory(name: '   ', type: 'expense');
      expect(error, equals('El nombre de la categoría no puede estar vacío.'));
    });

    test('should return false and set error when category type is invalid', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addCategory(name: 'Comida', type: 'invalid_type');
      expect(error, equals('El tipo de categoría debe ser gasto (expense) o ingreso (income).'));
    });

    test('should save category successfully and refresh state when arguments are valid', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addCategory(name: 'Salud', type: 'expense', icon: 'mgc_heart_line', color: 0xFF00FF00);
      expect(error, isNull);

      final state = container.read(financeVmProvider).value;
      expect(state, isNotNull);
      final hasSalud = state!.categories.any((c) => c.name == 'Salud' && c.type == 'expense' && c.icon == 'mgc_heart_line' && c.color == 0xFF00FF00);
      expect(hasSalud, isTrue);
    });
  });

  group('FinanceVm Transaction Balance Validation Tests', () {
    late AppDatabase db;
    late ProviderContainer container;
    late int expenseCategoryId;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
      await container.read(financeVmProvider.future);
      expenseCategoryId = await db.categoryDao.insertCategory(
        CategoriesCompanion.insert(name: 'Comida', type: 'expense'),
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    Future<void> setBalances({double cash = 0.0, double card = 0.0}) async {
      await db.balanceDao.updateBalances(
        Balance(id: 1, cashBalance: cash, cardBalance: card, stormLimit: 1000.0),
      );
    }

    test('expense in cash with insufficient balance returns Spanish error', () async {
      await setBalances(cash: 100.0);
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addTransaction(
        categoryId: expenseCategoryId,
        amount: 150.0,
        type: 'expense',
        paymentMethod: 'cash',
      );
      expect(error, isNotNull);
      expect(error, contains('Saldo insuficiente'));
      expect(error, contains('Efectivo'));
      // Data is preserved: provider still holds data, no transaction stored.
      expect(container.read(financeVmProvider).hasValue, isTrue);
      expect(container.read(financeVmProvider).value!.transactions, isEmpty);
    });

    test('expense in card with insufficient balance returns Spanish error', () async {
      await setBalances(card: 50.0);
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addTransaction(
        categoryId: expenseCategoryId,
        amount: 80.0,
        type: 'expense',
        paymentMethod: 'card',
      );
      expect(error, isNotNull);
      expect(error, contains('Saldo insuficiente'));
      expect(error, contains('Tarjeta'));
      expect(container.read(financeVmProvider).hasValue, isTrue);
      expect(container.read(financeVmProvider).value!.transactions, isEmpty);
    });

    test('addTransaction with amount <= 0 returns validation error', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addTransaction(
        categoryId: expenseCategoryId,
        amount: 0.0,
        type: 'expense',
        paymentMethod: 'cash',
      );
      expect(error, equals('El monto debe ser mayor a cero.'));
    });

    test('expense within balance succeeds and is stored', () async {
      await setBalances(cash: 500.0);
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.addTransaction(
        categoryId: expenseCategoryId,
        amount: 150.0,
        type: 'expense',
        paymentMethod: 'cash',
      );
      expect(error, isNull);
      final state = container.read(financeVmProvider).value!;
      expect(state.transactions, hasLength(1));
      expect(state.transactions.first.amount, 150.0);
    });
  });

  group('FinanceVm Savings Goal Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
      await container.read(financeVmProvider.future);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('addSavingsGoal with amount <= 0 returns validation error', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final (id, error) = await notifier.addSavingsGoal(
        name: 'Viaje',
        targetAmount: 0.0,
        targetDate: DateTime.now().add(const Duration(days: 30)),
      );
      expect(id, isNull);
      expect(error, equals('El monto objetivo debe ser mayor a cero.'));
    });

    test('addSavingsGoal with past date returns validation error', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final (id, error) = await notifier.addSavingsGoal(
        name: 'Viaje',
        targetAmount: 500.0,
        targetDate: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(id, isNull);
      expect(error, equals('La fecha objetivo no puede estar en el pasado.'));
    });

    test('allocateSavings exceeding remaining goal returns Spanish error', () async {
      final notifier = container.read(financeVmProvider.notifier);
      await db.balanceDao.updateBalances(
        const Balance(id: 1, cashBalance: 1000.0, cardBalance: 0.0, stormLimit: 1000.0),
      );
      final (goalId, createError) = await notifier.addSavingsGoal(
        name: 'Viaje',
        targetAmount: 500.0,
        targetDate: DateTime.now().add(const Duration(days: 30)),
      );
      expect(createError, isNull);
      expect(goalId, isNotNull);

      final firstError = await notifier.allocateSavings(
        goalId: goalId!,
        amount: 200.0,
        sourceBalanceType: 'cash',
      );
      expect(firstError, isNull);

      final error = await notifier.allocateSavings(
        goalId: goalId,
        amount: 400.0,
        sourceBalanceType: 'cash',
      );
      expect(error, isNotNull);
      expect(error, contains('sobrepasa el objetivo restante'));
      // Data preserved: goal still shows only the first allocation.
      final goals = await db.savingsDao.getGoals();
      expect(goals.single.savedAmount, 200.0);
    });
  });

  group('FinanceVm Storm Limit Tests', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
        ],
      );
      await container.read(financeVmProvider.future);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('updateStormLimit with negative value returns validation error', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.updateStormLimit(-10.0);
      expect(error, equals('El límite no puede ser negativo.'));
    });

    test('updateStormLimit with valid value succeeds and refreshes state', () async {
      final notifier = container.read(financeVmProvider.notifier);
      final error = await notifier.updateStormLimit(2500.0);
      expect(error, isNull);
      expect(container.read(financeVmProvider).value!.balances.stormLimit, 2500.0);
    });
  });
}
