import 'package:flutter_test/flutter_test.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';

/// Técnica de fechas deterministas:
///
/// - Las derivaciones que dependen del día/mes en curso leen el reloj de
///   [FinanceState.now], un parámetro opcional que en producción es null (se
///   usa `DateTime.now()`) y que acá fijamos en [_fixedNow] (domingo
///   2026-12-20 15:30). Así los tests no dependen del reloj real ni pueden
///   fallar al cruzar medianoche, mes o año.
/// - El resto de los datos usa fechas fijas alrededor de `DateTime(2026, 12,
///   20)` con helpers de transacciones, categorías y metas.
final DateTime _fixedNow = DateTime(2026, 12, 20, 15, 30);

Transaction tx({
  int id = 0,
  String type = 'expense',
  required double amount,
  DateTime? at,
  int categoryId = 1,
  String paymentMethod = 'cash',
  String? description,
}) {
  return Transaction(
    id: id,
    categoryId: categoryId,
    amount: amount,
    type: type,
    description: description,
    paymentMethod: paymentMethod,
    timestamp: at ?? _fixedNow,
  );
}

Category expenseCategory(int id, String name) =>
    Category(id: id, name: name, type: 'expense');

Category incomeCategory(int id, String name) =>
    Category(id: id, name: name, type: 'income');

SavingsGoal goal({
  int id = 1,
  String name = 'Meta',
  required double targetAmount,
  double savedAmount = 0,
  DateTime? targetDate,
}) {
  return SavingsGoal(
    id: id,
    name: name,
    targetAmount: targetAmount,
    targetDate: targetDate ?? DateTime(2027, 6, 30),
    savedAmount: savedAmount,
  );
}

FinanceState stateWith({
  Balance? balances,
  List<Transaction> transactions = const [],
  List<Category> categories = const [],
  List<SavingsGoal> goals = const [],
  DateTime? now,
}) {
  return FinanceState(
    balances: balances ??
        const Balance(id: 1, cashBalance: 0, cardBalance: 0, stormLimit: 1000),
    transactions: transactions,
    categories: categories,
    goals: goals,
    isLoading: false,
    now: now ?? _fixedNow,
  );
}

void main() {
  group('FinanceState · comportamiento previo preservado', () {
    test('initial() conserva sus valores por defecto', () {
      final state = FinanceState.initial();
      expect(state.balances.cashBalance, 0.0);
      expect(state.balances.cardBalance, 0.0);
      expect(state.balances.stormLimit, 1000.0);
      expect(state.transactions, isEmpty);
      expect(state.categories, isEmpty);
      expect(state.goals, isEmpty);
      expect(state.userProfile, isNull);
      expect(state.isLoading, isTrue);
      expect(state.errorMessage, isNull);
    });

    test('copyWith conserva campos no provistos y aplica los provistos', () {
      final initial = FinanceState.initial();
      final patched = initial.copyWith(isLoading: false, errorMessage: 'boom');
      expect(patched.isLoading, isFalse);
      expect(patched.errorMessage, 'boom');
      expect(patched.balances.stormLimit, 1000.0);
      expect(patched.transactions, same(initial.transactions));
      expect(patched.categories, same(initial.categories));
      expect(patched.goals, same(initial.goals));
    });

    test('copyWith preserva el reloj inyectado', () {
      final pinned = stateWith(
        transactions: [tx(id: 1, amount: 40, at: DateTime(2026, 12, 5))],
      );
      final patched = pinned.copyWith(goals: [goal(targetAmount: 100)]);
      expect(patched.monthExpense, 40);
      expect(patched.goals, hasLength(1));
    });
  });

  group('totalBalance', () {
    test('suma efectivo y tarjeta', () {
      final state = stateWith(
        balances: const Balance(
          id: 1,
          cashBalance: 1250.50,
          cardBalance: 890.00,
          stormLimit: 1000,
        ),
      );
      expect(state.totalBalance, 2140.50);
    });

    test('es 0 sin saldos', () {
      expect(stateWith().totalBalance, 0);
    });
  });

  group('monthExpense / monthIncome', () {
    test('solo suma el mes calendario en curso por tipo', () {
      final state = stateWith(
        transactions: [
          tx(id: 1, amount: 100, at: DateTime(2026, 12, 1, 0, 0)),
          tx(id: 2, amount: 50.25, at: DateTime(2026, 12, 20, 23, 59)),
          tx(id: 3, type: 'income', amount: 400, at: DateTime(2026, 12, 15)),
          tx(id: 4, amount: 999, at: DateTime(2026, 11, 30, 23, 59)),
          tx(id: 5, amount: 888, at: DateTime(2027, 1, 1, 0, 0)),
          tx(id: 6, amount: 777, at: DateTime(2025, 12, 20)),
          tx(id: 7, type: 'income', amount: 300, at: DateTime(2026, 11, 10)),
        ],
      );
      expect(state.monthExpense, 150.25);
      expect(state.monthIncome, 400);
    });

    test('sin movimientos del mes devuelve 0', () {
      final state = stateWith(
        transactions: [tx(id: 1, amount: 500, at: DateTime(2026, 11, 10))],
      );
      expect(state.monthExpense, 0);
      expect(state.monthIncome, 0);
    });
  });

  group('previousMonthExpense', () {
    test('suma solo los gastos del mes calendario anterior', () {
      final state = stateWith(
        transactions: [
          tx(id: 1, amount: 999, at: DateTime(2026, 12, 20)),
          tx(id: 2, amount: 300, at: DateTime(2026, 11, 1, 0, 0)),
          tx(id: 3, amount: 200, at: DateTime(2026, 11, 30, 23, 59)),
          tx(id: 4, type: 'income', amount: 500, at: DateTime(2026, 11, 15)),
          tx(id: 5, amount: 123, at: DateTime(2026, 10, 31, 23, 59)),
        ],
      );
      expect(state.previousMonthExpense, 500);
    });

    test('cruza el año (enero → diciembre del año anterior)', () {
      final state = stateWith(
        now: DateTime(2027, 1, 15, 10),
        transactions: [
          tx(id: 1, amount: 200, at: DateTime(2026, 12, 31, 23, 59)),
          tx(id: 2, amount: 40, at: DateTime(2027, 1, 2)),
          tx(id: 3, amount: 999, at: DateTime(2026, 11, 30)),
        ],
      );
      expect(state.monthExpense, 40);
      expect(state.previousMonthExpense, 200);
    });
  });

  group('expenseDeltaAmount / expenseDeltaPercent', () {
    test('delta positivo contra el mes anterior', () {
      final state = stateWith(
        transactions: [
          tx(id: 1, amount: 300, at: DateTime(2026, 12, 5)),
          tx(id: 2, amount: 200, at: DateTime(2026, 11, 5)),
        ],
      );
      expect(state.expenseDeltaAmount, 100);
      expect(state.expenseDeltaPercent, 50);
    });

    test('delta negativo cuando se gastó menos que el mes anterior', () {
      final state = stateWith(
        transactions: [
          tx(id: 1, amount: 150, at: DateTime(2026, 12, 5)),
          tx(id: 2, amount: 500, at: DateTime(2026, 11, 5)),
        ],
      );
      expect(state.expenseDeltaAmount, -350);
      expect(state.expenseDeltaPercent, -70);
    });

    test('porcentaje 0 cuando el mes anterior no tuvo gastos', () {
      final state = stateWith(
        transactions: [tx(id: 1, amount: 120, at: DateTime(2026, 12, 5))],
      );
      expect(state.previousMonthExpense, 0);
      expect(state.expenseDeltaAmount, 120);
      expect(state.expenseDeltaPercent, 0);
    });
  });

  group('weekTotals', () {
    test('7 días ascendentes de hace 6 días a hoy, con ceros en días vacíos', () {
      final state = stateWith(
        transactions: [
          tx(id: 1, amount: 30, at: DateTime(2026, 12, 20, 9)),
          tx(id: 2, type: 'income', amount: 100, at: DateTime(2026, 12, 20, 10)),
          tx(id: 3, amount: 45, at: DateTime(2026, 12, 18, 8)),
          tx(id: 4, type: 'income', amount: 10, at: DateTime(2026, 12, 14, 0, 0)),
          tx(id: 5, amount: 999, at: DateTime(2026, 12, 13, 23, 59)),
          tx(id: 6, amount: 888, at: DateTime(2026, 12, 21, 0, 0)),
        ],
      );
      final week = state.weekTotals;
      expect(week, hasLength(7));
      expect(
        week.map((d) => d.date).toList(),
        [
          DateTime(2026, 12, 14),
          DateTime(2026, 12, 15),
          DateTime(2026, 12, 16),
          DateTime(2026, 12, 17),
          DateTime(2026, 12, 18),
          DateTime(2026, 12, 19),
          DateTime(2026, 12, 20),
        ],
      );
      expect(week[0].income, 10);
      expect(week[0].expense, 0);
      expect(week[3].expense, 0);
      expect(week[4].expense, 45);
      expect(week[6].expense, 30);
      expect(week[6].income, 100);
      expect(week.fold<double>(0, (s, d) => s + d.expense), 75);
      expect(week.fold<double>(0, (s, d) => s + d.income), 110);
    });

    test('sin movimientos devuelve 7 días en cero', () {
      final week = stateWith().weekTotals;
      expect(week, hasLength(7));
      expect(week.every((d) => d.expense == 0 && d.income == 0), isTrue);
      expect(week.first.date, DateTime(2026, 12, 14));
      expect(week.last.date, DateTime(2026, 12, 20));
    });

    test('cruza el cambio de mes y año', () {
      final state = stateWith(
        now: DateTime(2027, 1, 3, 12),
        transactions: [
          tx(id: 1, amount: 25, at: DateTime(2026, 12, 28, 10)),
          tx(id: 2, amount: 15, at: DateTime(2027, 1, 3, 10)),
        ],
      );
      final week = state.weekTotals;
      expect(week, hasLength(7));
      expect(week.first.date, DateTime(2026, 12, 28));
      expect(week.first.expense, 25);
      expect(week.last.date, DateTime(2027, 1, 3));
      expect(week.last.expense, 15);
    });
  });

  group('cashShare / cardShare', () {
    test('proporción del saldo total en cada medio', () {
      final state = stateWith(
        balances: const Balance(
          id: 1,
          cashBalance: 750,
          cardBalance: 250,
          stormLimit: 1000,
        ),
      );
      expect(state.cashShare, closeTo(0.75, 1e-9));
      expect(state.cardShare, closeTo(0.25, 1e-9));
      expect(state.cashShare + state.cardShare, closeTo(1.0, 1e-9));
    });

    test('total 0 devuelve 0 en ambos medios', () {
      final state = stateWith(
        balances: const Balance(
          id: 1,
          cashBalance: 0,
          cardBalance: 0,
          stormLimit: 1000,
        ),
      );
      expect(state.cashShare, 0);
      expect(state.cardShare, 0);
    });
  });

  group('stormLimit / stormUsage / pazMentalScore / pazMentalStatus', () {
    test('stormLimit expone el límite del balance (nullable)', () {
      expect(
        stateWith(
          balances: const Balance(
            id: 1,
            cashBalance: 0,
            cardBalance: 0,
            stormLimit: 1200,
          ),
        ).stormLimit,
        1200,
      );
      expect(
        stateWith(
          balances: const Balance(id: 1, cashBalance: 0, cardBalance: 0),
        ).stormLimit,
        isNull,
      );
    });

    test('stormUsage = gasto del mes / límite; score = 1 - usage', () {
      final state = stateWith(
        transactions: [tx(id: 1, amount: 400, at: DateTime(2026, 12, 5))],
      );
      expect(state.stormUsage, closeTo(0.4, 1e-9));
      expect(state.pazMentalScore, closeTo(0.6, 1e-9));
      expect(state.pazMentalStatus, 'Al día');
    });

    test('gasto igual al límite sigue «Al día» con score 0', () {
      final state = stateWith(
        transactions: [tx(id: 1, amount: 1000, at: DateTime(2026, 12, 5))],
      );
      expect(state.stormUsage, 1);
      expect(state.pazMentalScore, 0);
      expect(state.pazMentalStatus, 'Al día');
    });

    test('gasto mayor al límite: «En alerta» y score clamp a 0', () {
      final state = stateWith(
        transactions: [tx(id: 1, amount: 1200, at: DateTime(2026, 12, 5))],
      );
      expect(state.stormUsage, closeTo(1.2, 1e-9));
      expect(state.pazMentalScore, 0);
      expect(state.pazMentalStatus, 'En alerta');
    });

    test('sin límite (null): usage 0, score 1 y umbral de finance_screen', () {
      final state = stateWith(
        balances: const Balance(id: 1, cashBalance: 0, cardBalance: 0),
        transactions: [tx(id: 1, amount: 300, at: DateTime(2026, 12, 5))],
      );
      expect(state.stormLimit, isNull);
      expect(state.stormUsage, 0);
      expect(state.pazMentalScore, 1);
      // finance_screen usa `stormLimit ?? 1000.0`: 300 <= 1000 → «Al día».
      expect(state.pazMentalStatus, 'Al día');
    });

    test('límite 0: usage 0, score 1; sin gasto «Al día», con gasto «En alerta»', () {
      const zeroLimit = Balance(
        id: 1,
        cashBalance: 0,
        cardBalance: 0,
        stormLimit: 0,
      );
      final withExpense = stateWith(
        balances: zeroLimit,
        transactions: [tx(id: 1, amount: 300, at: DateTime(2026, 12, 5))],
      );
      expect(withExpense.stormUsage, 0);
      expect(withExpense.pazMentalScore, 1);
      expect(withExpense.pazMentalStatus, 'En alerta');

      final noExpense = stateWith(balances: zeroLimit);
      expect(noExpense.stormUsage, 0);
      expect(noExpense.pazMentalScore, 1);
      expect(noExpense.pazMentalStatus, 'Al día');
    });
  });

  group('categoryStats', () {
    final comida = expenseCategory(1, 'Comida');
    final transporte = expenseCategory(2, 'Transporte');
    final ocio = expenseCategory(3, 'Ocio');
    final salario = incomeCategory(4, 'Salario');

    test('solo gastos del mes en curso, ordenadas por total descendente', () {
      final state = stateWith(
        categories: [comida, transporte, ocio, salario],
        transactions: [
          tx(id: 1, amount: 100, at: DateTime(2026, 12, 3), categoryId: 1),
          tx(id: 2, amount: 50, at: DateTime(2026, 12, 8), categoryId: 1),
          tx(id: 3, amount: 75, at: DateTime(2026, 12, 10), categoryId: 2),
          tx(id: 4, type: 'income', amount: 500, at: DateTime(2026, 12, 12), categoryId: 4),
          tx(id: 5, amount: 400, at: DateTime(2026, 11, 28), categoryId: 1),
          tx(id: 6, amount: 25, at: DateTime(2026, 12, 15), categoryId: 3),
        ],
      );
      final stats = state.categoryStats;
      expect(stats.map((s) => s.category.id).toList(), [1, 2, 3]);

      expect(stats[0].category, comida);
      expect(stats[0].total, 150);
      expect(stats[0].count, 2);
      expect(stats[0].share, closeTo(0.6, 1e-9));

      expect(stats[1].category, transporte);
      expect(stats[1].total, 75);
      expect(stats[1].count, 1);
      expect(stats[1].share, closeTo(0.3, 1e-9));

      expect(stats[2].category, ocio);
      expect(stats[2].total, 25);
      expect(stats[2].count, 1);
      expect(stats[2].share, closeTo(0.1, 1e-9));

      expect(stats.fold<double>(0, (s, x) => s + x.share), closeTo(1.0, 1e-9));
    });

    test('sin gastos del mes devuelve lista vacía', () {
      final state = stateWith(
        categories: [comida],
        transactions: [
          tx(id: 1, amount: 100, at: DateTime(2026, 11, 3), categoryId: 1),
        ],
      );
      expect(state.categoryStats, isEmpty);
    });
  });

  group('categoryById', () {
    test('mapea id → categoría', () {
      final comida = expenseCategory(1, 'Comida');
      final salario = incomeCategory(4, 'Salario');
      final state = stateWith(categories: [comida, salario]);
      expect(state.categoryById, {1: comida, 4: salario});
    });

    test('sin categorías devuelve mapa vacío', () {
      expect(stateWith().categoryById, isEmpty);
    });
  });

  group('goalProgress / spotlightGoal / totalSaved / counts', () {
    test('goalProgress clampa 0..1 y devuelve 0 si targetAmount <= 0', () {
      final state = stateWith();
      expect(state.goalProgress(goal(targetAmount: 100, savedAmount: 25)), 0.25);
      expect(state.goalProgress(goal(targetAmount: 100, savedAmount: 150)), 1);
      expect(state.goalProgress(goal(targetAmount: 100, savedAmount: -10)), 0);
      expect(state.goalProgress(goal(targetAmount: 0, savedAmount: 25)), 0);
    });

    test('spotlightGoal es la meta activa con mayor progreso', () {
      final g1 = goal(id: 1, name: 'Viaje', targetAmount: 100, savedAmount: 20);
      final g2 = goal(id: 2, name: 'Bici', targetAmount: 100, savedAmount: 60);
      final g3 = goal(id: 3, name: 'Fondo', targetAmount: 100, savedAmount: 100);
      final state = stateWith(goals: [g1, g2, g3]);
      expect(state.spotlightGoal, g2);
    });

    test('spotlightGoal sin activas devuelve la primera meta', () {
      final g1 = goal(id: 1, name: 'Viaje', targetAmount: 100, savedAmount: 120);
      final g2 = goal(id: 2, name: 'Bici', targetAmount: 100, savedAmount: 200);
      final state = stateWith(goals: [g1, g2]);
      expect(state.spotlightGoal, g1);
    });

    test('spotlightGoal es null sin metas', () {
      expect(stateWith().spotlightGoal, isNull);
    });

    test('totalSaved, activeGoalsCount y completedGoalsCount', () {
      final state = stateWith(
        goals: [
          goal(id: 1, targetAmount: 1000, savedAmount: 200),
          goal(id: 2, targetAmount: 1000, savedAmount: 1000),
          goal(id: 3, targetAmount: 1000, savedAmount: 1200),
        ],
      );
      expect(state.totalSaved, 2400);
      expect(state.activeGoalsCount, 1);
      expect(state.completedGoalsCount, 2);
    });

    test('sin metas: total 0 y contadores 0', () {
      final state = stateWith();
      expect(state.totalSaved, 0);
      expect(state.activeGoalsCount, 0);
      expect(state.completedGoalsCount, 0);
    });
  });

  group('dayGroups', () {
    test('agrupa por día descendente y ordena los movimientos del día', () {
      final state = stateWith(
        transactions: [
          tx(id: 5, type: 'expense', amount: 500, at: DateTime(2026, 11, 30, 10)),
          tx(id: 1, type: 'expense', amount: 30, at: DateTime(2026, 12, 20, 9)),
          tx(id: 3, type: 'income', amount: 100, at: DateTime(2026, 12, 19, 12)),
          tx(id: 4, type: 'income', amount: 20, at: DateTime(2026, 12, 20, 12)),
          tx(id: 2, type: 'expense', amount: 45, at: DateTime(2026, 12, 20, 18)),
        ],
      );
      final groups = state.dayGroups;
      expect(groups, hasLength(3));

      expect(groups[0].date, DateTime(2026, 12, 20));
      expect(groups[0].transactions.map((t) => t.id).toList(), [2, 4, 1]);
      expect(groups[0].expense, 75);
      expect(groups[0].income, 20);

      expect(groups[1].date, DateTime(2026, 12, 19));
      expect(groups[1].transactions.map((t) => t.id).toList(), [3]);
      expect(groups[1].expense, 0);
      expect(groups[1].income, 100);

      expect(groups[2].date, DateTime(2026, 11, 30));
      expect(groups[2].transactions.map((t) => t.id).toList(), [5]);
      expect(groups[2].expense, 500);
      expect(groups[2].income, 0);
    });

    test('sin movimientos devuelve lista vacía', () {
      expect(stateWith().dayGroups, isEmpty);
    });
  });

  group('dayShareOf', () {
    test('fracción del |amount| sobre el total del mismo día calendario', () {
      final a = tx(id: 1, amount: 30, at: DateTime(2026, 12, 20, 9));
      final b = tx(id: 2, amount: 45, at: DateTime(2026, 12, 20, 18));
      final c = tx(id: 3, type: 'income', amount: 25, at: DateTime(2026, 12, 20, 12));
      final otherDay = tx(id: 4, amount: 100, at: DateTime(2026, 12, 19, 12));
      final state = stateWith(transactions: [a, b, c, otherDay]);

      // Día 2026-12-20: |30| + |45| + |25| = 100.
      expect(state.dayShareOf(a), closeTo(0.30, 1e-9));
      expect(state.dayShareOf(b), closeTo(0.45, 1e-9));
      expect(state.dayShareOf(c), closeTo(0.25, 1e-9));
      expect(state.dayShareOf(otherDay), 1);
      expect(
        state.dayShareOf(a) + state.dayShareOf(b) + state.dayShareOf(c),
        closeTo(1.0, 1e-9),
      );
    });

    test('usa el valor absoluto del monto', () {
      final negative = tx(id: 1, amount: -50, at: DateTime(2026, 12, 20, 9));
      final positive = tx(id: 2, amount: 150, at: DateTime(2026, 12, 20, 10));
      final state = stateWith(transactions: [negative, positive]);
      expect(state.dayShareOf(negative), closeTo(0.25, 1e-9));
      expect(state.dayShareOf(positive), closeTo(0.75, 1e-9));
    });

    test('0 cuando el total del día es 0 o el día no tiene movimientos', () {
      final zero = tx(id: 1, amount: 0, at: DateTime(2026, 12, 20, 9));
      final state = stateWith(transactions: [zero]);
      expect(state.dayShareOf(zero), 0);

      final absent = tx(id: 9, amount: 50, at: DateTime(2026, 12, 1, 9));
      expect(stateWith().dayShareOf(absent), 0);
    });
  });

  group('clases derivadas', () {
    test('FinanceDayTotal: igualdad, hashCode y toString', () {
      final a = FinanceDayTotal(DateTime(2026, 12, 20), 10, 20);
      final b = FinanceDayTotal(DateTime(2026, 12, 20), 10, 20);
      final c = FinanceDayTotal(DateTime(2026, 12, 20), 10, 21);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('2026-12-20'));
    });

    test('FinanceCategoryStat: igualdad, hashCode y toString', () {
      final comida = expenseCategory(1, 'Comida');
      final a = FinanceCategoryStat(comida, 150, 2, 0.6);
      final b = FinanceCategoryStat(comida, 150, 2, 0.6);
      final c = FinanceCategoryStat(comida, 150, 2, 0.7);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('Comida'));
    });

    test('FinanceDayGroup: igualdad, hashCode y toString', () {
      final items = [tx(id: 1, amount: 10, at: DateTime(2026, 12, 20, 9))];
      final a = FinanceDayGroup(DateTime(2026, 12, 20), items, 0, 10);
      final b = FinanceDayGroup(DateTime(2026, 12, 20), [...items], 0, 10);
      final c = FinanceDayGroup(DateTime(2026, 12, 19), items, 0, 10);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(a.toString(), contains('2026-12-20'));
    });
  });
}
