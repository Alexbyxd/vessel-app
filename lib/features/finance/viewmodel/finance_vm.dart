import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/features/rewards/credit_rules.dart';
import 'package:vessel_app/features/rewards/rewards_providers.dart';

class FinanceState {
  final Balance balances;
  final List<Transaction> transactions;
  final List<Category> categories;
  final List<SavingsGoal> goals;
  final UserProfile? userProfile;
  final bool isLoading;
  final String? errorMessage;

  /// Fecha de referencia ("hoy") para las derivaciones que dependen del
  /// calendario (mes en curso, mes anterior y últimos 7 días). Si es null se
  /// usa `DateTime.now()` (producción); los tests la fijan para obtener fechas
  /// deterministas sin depender del reloj real.
  final DateTime? now;

  FinanceState({
    required this.balances,
    required this.transactions,
    required this.categories,
    required this.goals,
    this.userProfile,
    required this.isLoading,
    this.errorMessage,
    this.now,
  });

  factory FinanceState.initial() {
    return FinanceState(
      balances: const Balance(id: 1, cashBalance: 0.0, cardBalance: 0.0, stormLimit: 1000.0),
      transactions: [],
      categories: [],
      goals: [],
      userProfile: null,
      isLoading: true,
    );
  }

  FinanceState copyWith({
    Balance? balances,
    List<Transaction>? transactions,
    List<Category>? categories,
    List<SavingsGoal>? goals,
    UserProfile? userProfile,
    bool? isLoading,
    String? errorMessage,
    DateTime? now,
  }) {
    return FinanceState(
      balances: balances ?? this.balances,
      transactions: transactions ?? this.transactions,
      categories: categories ?? this.categories,
      goals: goals ?? this.goals,
      userProfile: userProfile ?? this.userProfile,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      now: now ?? this.now,
    );
  }

  // ---------------------------------------------------------------------------
  // Derivaciones puras (S18): solo leen balances/transactions/categories/goals,
  // sin consultas nuevas ni cambios de esquema. Importes en double; el
  // redondeo queda para la capa de presentación.
  // ---------------------------------------------------------------------------

  DateTime get _referenceNow => now ?? DateTime.now();

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Suma de `transactions` de un mes calendario, filtrando por `type`.
  double _monthSum(int year, int month, String type) {
    var total = 0.0;
    for (final tx in transactions) {
      if (tx.type != type) continue;
      final timestamp = tx.timestamp;
      if (timestamp.year == year && timestamp.month == month) {
        total += tx.amount;
      }
    }
    return total;
  }

  /// Saldo total: efectivo + tarjeta.
  double get totalBalance => balances.cashBalance + balances.cardBalance;

  /// Gasto del mes calendario en curso (el mes de [_referenceNow]).
  double get monthExpense {
    final ref = _referenceNow;
    return _monthSum(ref.year, ref.month, 'expense');
  }

  /// Ingreso del mes calendario en curso (el mes de [_referenceNow]).
  double get monthIncome {
    final ref = _referenceNow;
    return _monthSum(ref.year, ref.month, 'income');
  }

  /// Gasto del mes calendario anterior al de [_referenceNow].
  double get previousMonthExpense {
    final ref = _referenceNow;
    final previous = DateTime(ref.year, ref.month - 1, 1);
    return _monthSum(previous.year, previous.month, 'expense');
  }

  /// Diferencia absoluta del gasto contra el mes anterior (positiva = más).
  double get expenseDeltaAmount => monthExpense - previousMonthExpense;

  /// Variación porcentual del gasto contra el mes anterior (100.0 = +100%).
  /// Devuelve 0 si el mes anterior no tuvo gastos.
  double get expenseDeltaPercent {
    final previous = previousMonthExpense;
    if (previous == 0) return 0;
    return (monthExpense - previous) / previous * 100;
  }

  /// Gasto e ingreso de los últimos 7 días: de hace 6 días a hoy, ascendente.
  /// Los días sin movimientos quedan en 0.
  List<FinanceDayTotal> get weekTotals {
    final ref = _referenceNow;
    final days = <DateTime>[
      for (var offset = 6; offset >= 0; offset--)
        DateTime(ref.year, ref.month, ref.day - offset),
    ];
    final expenses = List<double>.filled(7, 0.0);
    final incomes = List<double>.filled(7, 0.0);
    for (final tx in transactions) {
      final timestamp = tx.timestamp;
      for (var i = 0; i < 7; i++) {
        if (!_sameDay(timestamp, days[i])) continue;
        if (tx.type == 'expense') {
          expenses[i] += tx.amount;
        } else if (tx.type == 'income') {
          incomes[i] += tx.amount;
        }
        break;
      }
    }
    return [
      for (var i = 0; i < 7; i++)
        FinanceDayTotal(days[i], expenses[i], incomes[i]),
    ];
  }

  /// Proporción (0..1) del saldo total en efectivo; 0 si el total es <= 0.
  double get cashShare {
    final total = totalBalance;
    if (total <= 0) return 0;
    return (balances.cashBalance / total).clamp(0.0, 1.0);
  }

  /// Proporción (0..1) del saldo total en tarjeta; 0 si el total es <= 0.
  double get cardShare {
    final total = totalBalance;
    if (total <= 0) return 0;
    return (balances.cardBalance / total).clamp(0.0, 1.0);
  }

  /// Límite mensual de la tormenta tal como está en el balance (nullable).
  double? get stormLimit => balances.stormLimit;

  /// Uso del límite: gasto del mes / límite (0 si no hay límite o es <= 0).
  double get stormUsage {
    final limit = stormLimit;
    if (limit == null || limit <= 0) return 0;
    return monthExpense / limit;
  }

  /// Paz Mental: 1 - uso del límite, acotado a 0..1.
  double get pazMentalScore => (1.0 - stormUsage).clamp(0.0, 1.0);

  /// Umbral y etiquetas tomados de `finance_screen.dart`: la pantalla usa
  /// `límite = balances.stormLimit ?? 1000.0` y está «Al día» mientras
  /// `monthExpense <= límite`; con límite <= 0, solo si el gasto del mes es 0.
  /// En cualquier otro caso, «En alerta».
  String get pazMentalStatus {
    final limit = stormLimit ?? 1000.0;
    final atDay = limit <= 0 ? monthExpense <= 0 : monthExpense <= limit;
    return atDay ? 'Al día' : 'En alerta';
  }

  /// Mapa id → categoría de las categorías cargadas.
  Map<int, Category> get categoryById => {
        for (final category in categories) category.id: category,
      };

  /// Ranking de categorías con gasto en el mes en curso, por total descendente.
  /// `share` es la fracción (0..1) del gasto total del mes ([monthExpense]).
  List<FinanceCategoryStat> get categoryStats {
    final ref = _referenceNow;
    final byId = categoryById;
    final totals = <int, double>{};
    final counts = <int, int>{};
    for (final tx in transactions) {
      if (tx.type != 'expense') continue;
      final timestamp = tx.timestamp;
      if (timestamp.year != ref.year || timestamp.month != ref.month) continue;
      totals[tx.categoryId] = (totals[tx.categoryId] ?? 0) + tx.amount;
      counts[tx.categoryId] = (counts[tx.categoryId] ?? 0) + 1;
    }
    final monthTotal = monthExpense;
    final stats = <FinanceCategoryStat>[];
    for (final entry in totals.entries) {
      final category = byId[entry.key];
      // Transacción sin categoría cargada: no hay Category que reportar.
      if (category == null) continue;
      final total = entry.value;
      stats.add(
        FinanceCategoryStat(
          category,
          total,
          counts[entry.key] ?? 0,
          monthTotal > 0 ? total / monthTotal : 0,
        ),
      );
    }
    stats.sort((a, b) {
      final byTotal = b.total.compareTo(a.total);
      if (byTotal != 0) return byTotal;
      final byCount = b.count.compareTo(a.count);
      if (byCount != 0) return byCount;
      return a.category.id.compareTo(b.category.id);
    });
    return stats;
  }

  /// Progreso de una meta en 0..1 (0 si `targetAmount <= 0`).
  double goalProgress(SavingsGoal goal) {
    if (goal.targetAmount <= 0) return 0;
    return (goal.savedAmount / goal.targetAmount).clamp(0.0, 1.0);
  }

  /// Meta destacada: la activa (progreso < 1) con mayor progreso; si no hay
  /// activas, la primera meta; null si no hay metas.
  SavingsGoal? get spotlightGoal {
    if (goals.isEmpty) return null;
    SavingsGoal? best;
    var bestProgress = -1.0;
    for (final goal in goals) {
      final progress = goalProgress(goal);
      if (progress < 1 && progress > bestProgress) {
        best = goal;
        bestProgress = progress;
      }
    }
    return best ?? goals.first;
  }

  /// Suma de `savedAmount` de todas las metas.
  double get totalSaved =>
      goals.fold<double>(0.0, (sum, goal) => sum + goal.savedAmount);

  /// Metas con progreso < 1.
  int get activeGoalsCount =>
      goals.where((goal) => goalProgress(goal) < 1).length;

  /// Metas con progreso >= 1.
  int get completedGoalsCount =>
      goals.where((goal) => goalProgress(goal) >= 1).length;

  /// Movimientos agrupados por día calendario (día más reciente primero y,
  /// dentro de cada día, movimientos más recientes primero).
  List<FinanceDayGroup> get dayGroups {
    final grouped = <DateTime, List<Transaction>>{};
    for (final tx in transactions) {
      final timestamp = tx.timestamp;
      final day = DateTime(timestamp.year, timestamp.month, timestamp.day);
      grouped.putIfAbsent(day, () => <Transaction>[]).add(tx);
    }
    final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final day in days) _buildDayGroup(day, grouped[day]!),
    ];
  }

  FinanceDayGroup _buildDayGroup(DateTime day, List<Transaction> items) {
    final sorted = List<Transaction>.from(items)
      ..sort((a, b) {
        final byTime = b.timestamp.compareTo(a.timestamp);
        if (byTime != 0) return byTime;
        return b.id.compareTo(a.id);
      });
    var income = 0.0;
    var expense = 0.0;
    for (final tx in sorted) {
      if (tx.type == 'income') {
        income += tx.amount;
      } else if (tx.type == 'expense') {
        expense += tx.amount;
      }
    }
    return FinanceDayGroup(
      day,
      List<Transaction>.unmodifiable(sorted),
      income,
      expense,
    );
  }

  /// Fracción de `|tx.amount|` sobre la suma de `|amount|` de todos los
  /// movimientos del mismo día calendario (0 si el total del día es 0).
  double dayShareOf(Transaction tx) {
    final target = tx.timestamp;
    var dayTotal = 0.0;
    for (final other in transactions) {
      if (_sameDay(other.timestamp, target)) {
        dayTotal += other.amount.abs();
      }
    }
    if (dayTotal == 0) return 0;
    return tx.amount.abs() / dayTotal;
  }
}

class FinanceVm extends AsyncNotifier<FinanceState> {
  @override
  FutureOr<FinanceState> build() async {
    return _fetchData();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchData());
  }

  /// T6: refresh quirúrgico — re-lee solo las partes afectadas por el write.
  /// Si no hay estado previo (p.ej. error en build), cae a [refresh] completo.
  /// Devuelve true si el parche parcial se aplicó, false si hizo fallback.
  Future<bool> _patchState({
    Balance? balances,
    List<Transaction>? transactions,
    List<Category>? categories,
    List<SavingsGoal>? goals,
  }) async {
    final current = state.value;
    if (current == null) {
      await refresh();
      return false;
    }
    state = AsyncData(
      current.copyWith(
        balances: balances,
        transactions: transactions,
        categories: categories,
        goals: goals,
        isLoading: false,
      ),
    );
    return true;
  }

  Future<FinanceState> _fetchData() async {
    final db = ref.read(dbProvider);
    final balances = await db.balanceDao.getBalances();
    final categories = await db.categoryDao.getCategories();
    final transactions = await db.transactionDao.getTransactions();
    final goals = await db.savingsDao.getGoals();
    final user = await db.userProfileDao.getUserProfile();

    // Sort transactions by date descending
    transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return FinanceState(
      balances: balances,
      categories: categories,
      transactions: transactions,
      goals: goals,
      userProfile: user,
      isLoading: false,
    );
  }

  Future<String?> addTransaction({
    required int categoryId,
    required double amount,
    required String type,
    required String paymentMethod,
    String? description,
  }) async {
    if (amount <= 0) {
      return 'El monto debe ser mayor a cero.';
    }

    try {
      final db = ref.read(dbProvider);

      // Validate insufficient balance for expenses
      if (type == 'expense') {
        final currentBalances = await db.balanceDao.getBalances();
        final available = paymentMethod == 'card'
            ? currentBalances.cardBalance
            : currentBalances.cashBalance;
        if (amount > available) {
          final methodName = paymentMethod == 'card' ? 'Tarjeta' : 'Efectivo';
          return 'Saldo insuficiente en $methodName para realizar este gasto (disponible: Bs. ${available.clamp(0.0, double.infinity).toStringAsFixed(2)}).';
        }
      }

      final timestamp = DateTime.now();
      await db.transactionDao.createTransactionAndUpdateBalance(
        TransactionsCompanion.insert(
          categoryId: categoryId,
          amount: amount,
          type: type,
          paymentMethod: paymentMethod,
          description: Value(description),
          timestamp: timestamp,
        ),
      );
      await _awardReward(
        amount: creditsForTransaction,
        reason: 'Transacción registrada',
        sourceKey: 'transaction:${_formatIsoDate(timestamp)}',
      );
      // T6: solo cambian transacciones+balances; no re-leer goals ni perfil.
      final balances = await db.balanceDao.getBalances();
      final transactions = await db.transactionDao.getTransactions();
      transactions.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      await _patchState(balances: balances, transactions: transactions);
      return null; // Success
    } catch (e) {
      return 'Error al guardar la transacción: $e';
    }
  }

  Future<String?> addCategory({
    required String name,
    required String type,
    String? icon,
    int? color,
  }) async {
    if (name.trim().isEmpty) {
      return 'El nombre de la categoría no puede estar vacío.';
    }
    if (type != 'expense' && type != 'income') {
      return 'El tipo de categoría debe ser gasto (expense) o ingreso (income).';
    }

    try {
      final db = ref.read(dbProvider);
      await db.categoryDao.insertCategory(
        CategoriesCompanion.insert(
          name: name,
          type: type,
          icon: Value(icon),
          color: Value(color),
        ),
      );
      // T6: solo cambian las categorías; no re-leer goals, balances ni perfil.
      final categories = await db.categoryDao.getCategories();
      await _patchState(categories: categories);
      return null;
    } catch (e) {
      return 'Error al guardar la categoría: $e';
    }
  }

  Future<(int? id, String? error)> addSavingsGoal({
    required String name,
    required double targetAmount,
    required DateTime targetDate,
  }) async {
    if (targetAmount <= 0) {
      return (null, 'El monto objetivo debe ser mayor a cero.');
    }
    if (name.trim().isEmpty) {
      return (null, 'El nombre de la meta no puede estar vacío.');
    }

    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    if (targetDate.isBefore(todayMidnight)) {
      return (null, 'La fecha objetivo no puede estar en el pasado.');
    }

    try {
      final db = ref.read(dbProvider);
      final id = await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: name,
          targetAmount: targetAmount,
          targetDate: targetDate,
          savedAmount: const Value(0.0),
        ),
      );
      // T6: crear meta no toca balances; solo re-leer goals.
      final goals = await db.savingsDao.getGoals();
      await _patchState(goals: goals);
      return (id, null);
    } catch (e) {
      return (null, 'Error al crear la meta de ahorro: $e');
    }
  }

  Future<String?> allocateSavings({
    required int goalId,
    required double amount,
    required String sourceBalanceType,
  }) async {
    if (amount <= 0) {
      return 'El monto a asignar debe ser mayor a cero.';
    }

    try {
      final db = ref.read(dbProvider);

      // Verify it does not exceed remaining deficit
      final goals = await db.savingsDao.getGoals();
      final goal = goals.firstWhere((g) => g.id == goalId);
      final remaining = goal.targetAmount - goal.savedAmount;
      if (amount > remaining) {
        return 'No podés asignar Bs. ${amount.toStringAsFixed(2)} ya que sobrepasa el objetivo restante de Bs. ${remaining.toStringAsFixed(2)}.';
      }

      // Pre-check balance to display a descriptive error in Spanish
      final currentBalances = await db.balanceDao.getBalances();
      final isCard = sourceBalanceType == 'card';
      final available = isCard ? currentBalances.cardBalance : currentBalances.cashBalance;
      if (amount > available) {
        final methodName = isCard ? 'Tarjeta' : 'Efectivo';
        return 'Saldo insuficiente en $methodName para realizar esta asignación (disponible: Bs. ${available.clamp(0.0, double.infinity).toStringAsFixed(2)}).';
      }

      await db.savingsDao.createAllocationAndUpdateBalances(
        SavingsAllocationsCompanion.insert(
          goalId: goalId,
          amount: amount,
          sourceBalanceType: sourceBalanceType,
          timestamp: DateTime.now(),
        ),
      );
      // T6: la asignación mueve balances y goals; resto intacto.
      final balances = await db.balanceDao.getBalances();
      final updatedGoals = await db.savingsDao.getGoals();
      await _patchState(balances: balances, goals: updatedGoals);
      for (final goal in updatedGoals) {
        if (goal.id == goalId && goal.savedAmount >= goal.targetAmount) {
          await _awardReward(
            amount: creditsForGoal,
            reason: 'Meta de ahorro alcanzada',
            sourceKey: 'goal:$goalId',
          );
          break;
        }
      }
      return null;
    } catch (e) {
      if (e is StateError && e.message.contains('Insufficient balance')) {
        final methodName = sourceBalanceType == 'card' ? 'Tarjeta' : 'Efectivo';
        return 'Saldo insuficiente en $methodName para realizar esta asignación.';
      }
      return 'Error al asignar fondos: $e';
    }
  }

  Future<String?> updateStormLimit(double newLimit) async {
    if (newLimit < 0) {
      return 'El límite no puede ser negativo.';
    }
    try {
      final db = ref.read(dbProvider);
      final currentBalances = await db.balanceDao.getBalances();
      final updated = currentBalances.copyWith(stormLimit: Value(newLimit));
      await db.balanceDao.updateBalances(updated);
      // T6: solo cambia el balance; no re-leer lo demás.
      await _patchState(balances: updated);
      return null;
    } catch (e) {
      return 'Error al actualizar el límite de alerta: $e';
    }
  }

  Future<String?> transferBalances({
    required double amount,
    required String fromType,
    required String toType,
  }) async {
    if (amount <= 0) {
      return 'El monto a transferir debe ser mayor a cero.';
    }
    if (fromType == toType) {
      return 'La cuenta de origen y destino deben ser diferentes.';
    }
    try {
      final db = ref.read(dbProvider);
      final currentBalances = await db.balanceDao.getBalances();
      final fromAvailable = fromType == 'card'
          ? currentBalances.cardBalance
          : currentBalances.cashBalance;
      if (amount > fromAvailable) {
        final fromName = fromType == 'card' ? 'Tarjeta' : 'Efectivo';
        return 'Saldo insuficiente en $fromName (disponible: Bs. ${fromAvailable.clamp(0.0, double.infinity).toStringAsFixed(2)}).';
      }
      final newCash = fromType == 'cash'
          ? currentBalances.cashBalance - amount
          : currentBalances.cashBalance + amount;
      final newCard = fromType == 'card'
          ? currentBalances.cardBalance - amount
          : currentBalances.cardBalance + amount;
      final updated = currentBalances.copyWith(
        cashBalance: newCash,
        cardBalance: newCard,
      );
      await db.balanceDao.updateBalances(updated);
      await _patchState(balances: updated);
      return null;
    } catch (e) {
      return 'Error al realizar la transferencia: $e';
    }
  }

  Future<String?> adjustBalances({
    required double newCashBalance,
    required double newCardBalance,
  }) async {
    if (newCashBalance < 0 || newCardBalance < 0) {
      return 'Los saldos no pueden ser negativos.';
    }
    try {
      final db = ref.read(dbProvider);
      final currentBalances = await db.balanceDao.getBalances();
      final updated = currentBalances.copyWith(
        cashBalance: newCashBalance,
        cardBalance: newCardBalance,
      );
      await db.balanceDao.updateBalances(updated);
      await _patchState(balances: updated);
      return null;
    } catch (e) {
      return 'Error al ajustar los saldos: $e';
    }
  }

  Future<String?> withdrawSavings({
    required int goalId,
    required double amount,
    required String targetBalanceType,
  }) async {
    if (amount <= 0) {
      return 'El monto a retirar debe ser mayor a cero.';
    }
    try {
      final db = ref.read(dbProvider);
      final goals = await db.savingsDao.getGoals();
      final goal = goals.firstWhere((g) => g.id == goalId);
      if (amount > goal.savedAmount) {
        return 'No podés retirar más de lo ahorrado (disponible: Bs. ${goal.savedAmount.toStringAsFixed(2)}).';
      }
      final isCard = targetBalanceType == 'card';
      final currentBalances = await db.balanceDao.getBalances();
      final updatedBalances = currentBalances.copyWith(
        cardBalance: isCard
            ? currentBalances.cardBalance + amount
            : currentBalances.cardBalance,
        cashBalance: !isCard
            ? currentBalances.cashBalance + amount
            : currentBalances.cashBalance,
      );
      await db.balanceDao.updateBalances(updatedBalances);

      final updatedGoal = goal.copyWith(
        savedAmount: goal.savedAmount - amount,
      );
      await (db.update(db.savingsGoals)..where((t) => t.id.equals(goalId)))
          .write(
        SavingsGoalsCompanion(savedAmount: Value(updatedGoal.savedAmount)),
      );
      final updatedGoalsList = await db.savingsDao.getGoals();
      await _patchState(balances: updatedBalances, goals: updatedGoalsList);
      return null;
    } catch (e) {
      return 'Error al retirar fondos: $e';
    }
  }

  Future<void> _awardReward({
    required int amount,
    required String reason,
    required String sourceKey,
  }) async {
    try {
      final ev = await ref.read(rewardsServiceProvider).award(
            amount: amount,
            reason: reason,
            sourceKey: sourceKey,
          );
      if (ev != null && ref.mounted) {
        ref.read(rewardFeedProvider.notifier).state = ev;
      }
    } catch (_) {
      // Los créditos son un extra: nunca rompen la operación financiera.
    }
  }

  String _formatIsoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  Future<String?> deleteSavingsGoal(int goalId) async {
    try {
      final db = ref.read(dbProvider);
      await db.savingsDao.deleteGoal(goalId);
      // T6: el borrado reembolsa balances y quita la meta; resto intacto.
      final balances = await db.balanceDao.getBalances();
      final goals = await db.savingsDao.getGoals();
      await _patchState(balances: balances, goals: goals);
      return null;
    } catch (e) {
      return 'Error al eliminar la meta de ahorro: $e';
    }
  }
}

final financeVmProvider = AsyncNotifierProvider<FinanceVm, FinanceState>(() {
  return FinanceVm();
});

/// Gasto e ingreso de un día calendario (elemento de [FinanceState.weekTotals]).
class FinanceDayTotal {
  final DateTime date;
  final double expense;
  final double income;

  const FinanceDayTotal(this.date, this.expense, this.income);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FinanceDayTotal &&
        other.date == date &&
        other.expense == expense &&
        other.income == income;
  }

  @override
  int get hashCode => Object.hash(date, expense, income);

  @override
  String toString() =>
      'FinanceDayTotal(${date.toIso8601String()}, expense: $expense, income: $income)';
}

/// Resumen de gasto del mes en curso para una categoría
/// (elemento de [FinanceState.categoryStats]).
class FinanceCategoryStat {
  final Category category;
  final double total;
  final int count;
  final double share;

  const FinanceCategoryStat(this.category, this.total, this.count, this.share);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FinanceCategoryStat &&
        other.category == category &&
        other.total == total &&
        other.count == count &&
        other.share == share;
  }

  @override
  int get hashCode => Object.hash(category, total, count, share);

  @override
  String toString() =>
      'FinanceCategoryStat(${category.name}, total: $total, count: $count, share: $share)';
}

/// Movimientos de un día calendario (elemento de [FinanceState.dayGroups]).
class FinanceDayGroup {
  final DateTime date;
  final List<Transaction> transactions;
  final double income;
  final double expense;

  const FinanceDayGroup(
    this.date,
    this.transactions,
    this.income,
    this.expense,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FinanceDayGroup &&
        other.date == date &&
        other.income == income &&
        other.expense == expense &&
        _sameTransactionList(other.transactions, transactions);
  }

  @override
  int get hashCode =>
      Object.hash(date, income, expense, Object.hashAll(transactions));

  @override
  String toString() =>
      'FinanceDayGroup(${date.toIso8601String()}, transactions: ${transactions.length}, '
      'income: $income, expense: $expense)';
}

bool _sameTransactionList(List<Transaction> a, List<Transaction> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
