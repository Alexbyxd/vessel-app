import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:vessel_app/core/providers.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/settings/services/backup_service.dart';
import 'package:vessel_app/features/settings/services/preferences_service.dart';
import 'package:vessel_app/features/settings/viewmodel/settings_vm.dart';

void main() {
  group('SettingsVm Tests', () {
    late AppDatabase db;
    late Directory tempDir;
    late ProviderContainer container;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('vessel_settings_vm_test_');

      container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
          preferencesServiceProvider.overrideWithValue(
            PreferencesService(documentsDirectoryProvider: () async => tempDir),
          ),
          backupServiceProvider.overrideWithValue(
            BackupService(documentsDirectoryProvider: () async => tempDir),
          ),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('Initial state loads correctly with empty/default data', () async {
      final vm = container.read(settingsVmProvider.notifier);
      await vm.loadSettings();

      final state = container.read(settingsVmProvider);
      expect(state.isLoading, isFalse);
      expect(state.userProfile, isNull);
      expect(state.currencySymbol, equals('Bs.'));
      expect(state.balance, isNotNull); // Auto initialized by BalanceDao
      expect(state.formattedDbSize, isNotNull);
    });

    test('updateProfile saves user profile and updates state', () async {
      final vm = container.read(settingsVmProvider.notifier);
      final birthday = DateTime.utc(1995, 3, 20);

      final success = await vm.updateProfile(
        name: 'Capitán Alex',
        birthday: birthday,
        age: 31,
      );

      expect(success, isTrue);

      final state = container.read(settingsVmProvider);
      expect(state.userProfile, isNotNull);
      expect(state.userProfile!.fullName, equals('Capitán Alex'));
      expect(state.userProfile!.age, equals(31));
      expect(state.userProfile!.birthday, equals(birthday));
      expect(state.successMessage, contains('Perfil actualizado'));

      // Check in DB directly
      final dbUser = await db.userProfileDao.getUserProfile();
      expect(dbUser?.fullName, equals('Capitán Alex'));
    });

    test('updateProfile fails with empty name or negative age', () async {
      final vm = container.read(settingsVmProvider.notifier);

      final failName = await vm.updateProfile(
        name: '',
        birthday: DateTime.now(),
        age: 25,
      );
      expect(failName, isFalse);
      expect(container.read(settingsVmProvider).errorMessage, isNotNull);

      final failAge = await vm.updateProfile(
        name: 'Test',
        birthday: DateTime.now(),
        age: -5,
      );
      expect(failAge, isFalse);
      expect(container.read(settingsVmProvider).errorMessage, isNotNull);
    });

    test('updateMonthlyBudget updates MonthlyBudget and stormLimit in Balances', () async {
      final vm = container.read(settingsVmProvider.notifier);

      final success = await vm.updateMonthlyBudget(1500.0);
      expect(success, isTrue);

      final state = container.read(settingsVmProvider);
      expect(state.monthlyBudget, isNotNull);
      expect(state.monthlyBudget!.limitAmount, equals(1500.0));
      expect(state.balance?.stormLimit, equals(1500.0));

      final now = DateTime.now();
      final budget = await db.monthlyBudgetDao.getBudgetFor(now.year, now.month);
      expect(budget?.limitAmount, equals(1500.0));

      final balance = await db.balanceDao.getBalances();
      expect(balance.stormLimit, equals(1500.0));
    });

    test('updateCurrencySymbol updates preferences and state', () async {
      final vm = container.read(settingsVmProvider.notifier);

      await vm.updateCurrencySymbol('\$');
      expect(container.read(settingsVmProvider).currencySymbol, equals('\$'));

      // Verify re-reading via loadSettings retains preference
      await vm.loadSettings();
      expect(container.read(settingsVmProvider).currencySymbol, equals('\$'));
    });

    test('exportBackupJson and exportTransactionsCsv generate files', () async {
      final vm = container.read(settingsVmProvider.notifier);

      // Seed a profile
      await vm.updateProfile(
        name: 'Capitana Morgan',
        birthday: DateTime.utc(1990, 1, 1),
        age: 36,
      );

      final backupResult = await vm.exportBackupJson();
      expect(backupResult, isNotNull);
      expect(File(backupResult!.$2).existsSync(), isTrue);

      final csvResult = await vm.exportTransactionsCsv();
      expect(csvResult, isNotNull);
      expect(File(csvResult!.$2).existsSync(), isTrue);
    });

    test('importBackupJson restores state from JSON', () async {
      final vm = container.read(settingsVmProvider.notifier);

      await vm.updateProfile(
        name: 'Capitán Original',
        birthday: DateTime.utc(1985, 5, 5),
        age: 41,
      );
      final backup = await vm.exportBackupJson();

      // Factory reset
      await vm.factoryReset();
      expect(container.read(settingsVmProvider).userProfile, isNull);

      // Restore
      final restored = await vm.importBackupJson(backup!.$1);
      expect(restored, isTrue);

      final state = container.read(settingsVmProvider);
      expect(state.userProfile?.fullName, equals('Capitán Original'));
    });

    test('factoryReset wipes all data and resets state', () async {
      final vm = container.read(settingsVmProvider.notifier);

      await vm.updateProfile(
        name: 'Capitán Jack',
        birthday: DateTime.utc(1980, 2, 2),
        age: 46,
      );

      final result = await vm.factoryReset();
      expect(result, isTrue);

      final dbUser = await db.userProfileDao.getUserProfile();
      expect(dbUser, isNull);

      final state = container.read(settingsVmProvider);
      expect(state.userProfile, isNull);
    });
  });
}
