import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/core/providers.dart';

class FinanceState {
  final Balance balances;
  final List<Transaction> transactions;
  final List<Category> categories;
  final List<SavingsGoal> goals;
  final UserProfile? userProfile;
  final bool isLoading;
  final String? errorMessage;

  FinanceState({
    required this.balances,
    required this.transactions,
    required this.categories,
    required this.goals,
    this.userProfile,
    required this.isLoading,
    this.errorMessage,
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
  }) {
    return FinanceState(
      balances: balances ?? this.balances,
      transactions: transactions ?? this.transactions,
      categories: categories ?? this.categories,
      goals: goals ?? this.goals,
      userProfile: userProfile ?? this.userProfile,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
    );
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

      await db.transactionDao.createTransactionAndUpdateBalance(
        TransactionsCompanion.insert(
          categoryId: categoryId,
          amount: amount,
          type: type,
          paymentMethod: paymentMethod,
          description: Value(description),
          timestamp: DateTime.now(),
        ),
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
