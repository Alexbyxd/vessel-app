import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/calendar/viewmodel/calendar_vm.dart';
import 'package:vessel_app/features/dashboard/viewmodel/dashboard_vm.dart';
import 'package:vessel_app/features/diary/viewmodel/diary_vm.dart';
import 'package:vessel_app/features/finance/viewmodel/finance_vm.dart';
import 'package:vessel_app/features/focus/viewmodel/focus_vm.dart';
import '../models/settings_state.dart';
import '../services/backup_service.dart';
import '../services/preferences_service.dart';

class SettingsVm extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    return SettingsState.initial().copyWith(isLoading: false);
  }

  void clearMessages() {
    if (!ref.mounted) return;
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<void> loadSettings() async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      final prefs = ref.read(preferencesServiceProvider);
      final backupService = ref.read(backupServiceProvider);

      final user = await db.userProfileDao.getUserProfile();
      final balance = await db.balanceDao.getBalances();
      final now = DateTime.now();
      final budget = await db.monthlyBudgetDao.getBudgetFor(now.year, now.month);
      final currency = await prefs.getCurrencySymbol();
      final dbSize = await backupService.getDatabaseSize();

      if (!ref.mounted) return;
      state = state.copyWith(
        userProfile: user,
        balance: balance,
        monthlyBudget: budget,
        currencySymbol: currency,
        dbSizeBytes: dbSize,
        isLoading: false,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al cargar la configuración: $e',
      );
    }
  }

  Future<bool> updateProfile({
    required String name,
    required DateTime birthday,
    required int age,
  }) async {
    if (name.trim().isEmpty) {
      state = state.copyWith(errorMessage: 'El nombre no puede estar vacío.');
      return false;
    }
    if (age < 0) {
      state = state.copyWith(errorMessage: 'La edad no puede ser negativa.');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: name.trim(),
          age: age,
          birthday: birthday,
        ),
      );
      final updatedUser = await db.userProfileDao.getUserProfile();
      ref.invalidate(currentUserProvider);
      ref.invalidate(dashboardVmProvider);

      if (!ref.mounted) return true;
      state = state.copyWith(
        userProfile: updatedUser,
        isLoading: false,
        successMessage: 'Perfil actualizado con éxito.',
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al actualizar el perfil: $e',
      );
      return false;
    }
  }

  Future<bool> updateMonthlyBudget(double limitAmount) async {
    if (limitAmount <= 0) {
      state = state.copyWith(errorMessage: 'El presupuesto debe ser mayor a cero.');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      final now = DateTime.now();

      // 1. Upsert monthly budget for current month & year
      await db.monthlyBudgetDao.upsertBudget(
        MonthlyBudgetsCompanion.insert(
          limitAmount: limitAmount,
          year: now.year,
          month: now.month,
        ),
      );

      // 2. Update stormLimit in balances table
      final currentBalance = await db.balanceDao.getBalances();
      final updatedBalance = currentBalance.copyWith(
        stormLimit: Value(limitAmount),
      );
      await db.balanceDao.updateBalances(updatedBalance);

      final budget = await db.monthlyBudgetDao.getBudgetFor(now.year, now.month);
      ref.invalidate(dashboardVmProvider);
      ref.invalidate(financeVmProvider);

      if (!ref.mounted) return true;
      state = state.copyWith(
        monthlyBudget: budget,
        balance: updatedBalance,
        isLoading: false,
        successMessage: 'Presupuesto mensual actualizado correctamente.',
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al actualizar el presupuesto: $e',
      );
      return false;
    }
  }

  Future<void> updateCurrencySymbol(String symbol) async {
    try {
      final prefs = ref.read(preferencesServiceProvider);
      await prefs.setCurrencySymbol(symbol);
      if (!ref.mounted) return;
      state = state.copyWith(
        currencySymbol: symbol,
        successMessage: 'Símbolo monetario actualizado a $symbol',
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        errorMessage: 'Error al actualizar el símbolo monetario: $e',
      );
    }
  }

  Future<(String json, String path)?> exportBackupJson() async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      final backupService = ref.read(backupServiceProvider);
      final jsonStr = await backupService.exportDatabaseToJson(db);
      final filePath = await backupService.saveBackupToFile(jsonStr);
      final dbSize = await backupService.getDatabaseSize();

      if (!ref.mounted) return (jsonStr, filePath);
      state = state.copyWith(
        isLoading: false,
        dbSizeBytes: dbSize,
        successMessage: 'Copia de seguridad exportada con éxito.',
      );
      return (jsonStr, filePath);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al exportar la copia de seguridad: $e',
      );
      return null;
    }
  }

  Future<(String csv, String path)?> exportTransactionsCsv() async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      final backupService = ref.read(backupServiceProvider);
      final csvStr = await backupService.exportTransactionsToCsv(db);
      final filePath = await backupService.saveCsvToFile(csvStr);

      if (!ref.mounted) return (csvStr, filePath);
      state = state.copyWith(
        isLoading: false,
        successMessage: 'Transacciones exportadas a CSV con éxito.',
      );
      return (csvStr, filePath);
    } catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al exportar transacciones: $e',
      );
      return null;
    }
  }

  Future<bool> importBackupJson(String jsonString) async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      final backupService = ref.read(backupServiceProvider);
      await backupService.importDatabaseFromJson(db, jsonString);

      // Invalidate all dependent providers
      ref.invalidate(currentUserProvider);
      ref.invalidate(dashboardVmProvider);
      ref.invalidate(financeVmProvider);
      ref.invalidate(diaryVmProvider);
      ref.invalidate(calendarVmProvider);
      ref.invalidate(focusVmProvider);

      await loadSettings();
      if (!ref.mounted) return true;
      state = state.copyWith(
        successMessage: 'Copia de seguridad restaurada con éxito.',
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al restaurar la copia de seguridad: $e',
      );
      return false;
    }
  }

  Future<bool> factoryReset() async {
    state = state.copyWith(isLoading: true, clearError: true, clearSuccess: true);
    try {
      final db = ref.read(dbProvider);
      final backupService = ref.read(backupServiceProvider);
      final prefs = ref.read(preferencesServiceProvider);

      await backupService.factoryResetDatabase(db);
      await prefs.clearPreferences();

      ref.invalidate(currentUserProvider);
      ref.invalidate(dashboardVmProvider);
      ref.invalidate(financeVmProvider);
      ref.invalidate(diaryVmProvider);
      ref.invalidate(calendarVmProvider);
      ref.invalidate(focusVmProvider);

      if (!ref.mounted) return true;
      state = SettingsState.initial().copyWith(
        isLoading: false,
        successMessage: 'Datos restablecidos de fábrica con éxito.',
      );
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error al restablecer la base de datos: $e',
      );
      return false;
    }
  }
}

final settingsVmProvider = NotifierProvider<SettingsVm, SettingsState>(() {
  return SettingsVm();
});
