import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/settings/services/backup_service.dart';

void main() {
  group('BackupService Tests', () {
    late AppDatabase db;
    late Directory tempDir;
    late BackupService backupService;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('vessel_backup_test_');
      backupService = BackupService(
        documentsDirectoryProvider: () async => tempDir,
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<void> seedTestData() async {
      // 1. User profile
      await db.userProfileDao.upsertUserProfile(
        UserProfilesCompanion.insert(
          id: const Value(1),
          fullName: 'Capitán Nemo',
          age: 45,
          birthday: DateTime.utc(1980, 5, 15),
        ),
      );

      // 2. Balances
      await db.balanceDao.updateBalances(
        const Balance(
          id: 1,
          cashBalance: 250.0,
          cardBalance: 1200.0,
          stormLimit: 800.0,
        ),
      );

      // 3. Category & Transaction
      final catId = await db.categoryDao.insertCategory(
        CategoriesCompanion.insert(
          name: 'Suministros',
          color: const Value(0xFF2A6767),
          icon: const Value('mgc_box_line'),
          type: 'expense',
        ),
      );

      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          categoryId: catId,
          amount: 50.0,
          type: 'expense',
          paymentMethod: 'cash',
          description: const Value('Víveres de alta mar'),
          timestamp: DateTime.utc(2026, 6, 20, 10, 30),
        ),
      );

      // 4. Savings Goal & Allocation
      final goalId = await db.savingsDao.createGoal(
        SavingsGoalsCompanion.insert(
          name: 'Nuevo Sextante',
          targetAmount: 300.0,
          targetDate: DateTime.utc(2026, 12, 31),
          savedAmount: const Value(100.0),
        ),
      );

      await db.into(db.savingsAllocations).insert(
        SavingsAllocationsCompanion.insert(
          goalId: goalId,
          amount: 100.0,
          sourceBalanceType: 'card',
          timestamp: DateTime.utc(2026, 6, 21),
        ),
      );

      // 5. Monthly Budget
      await db.monthlyBudgetDao.upsertBudget(
        MonthlyBudgetsCompanion.insert(
          limitAmount: 800.0,
          year: 2026,
          month: 6,
        ),
      );

      // 6. Diary Entry
      await db.into(db.diaryEntries).insert(
        DiaryEntriesCompanion.insert(
          title: 'Mar en calma',
          content: 'Navegación sin contratiempos hoy.',
          mood: 'calm',
          date: DateTime.utc(2026, 6, 20),
        ),
      );

      // 7. Focus Session
      await db.into(db.focusSessions).insert(
        FocusSessionsCompanion.insert(
          plannedDurationSecs: 1500,
          actualDurationSecs: 1500,
          restDurationSecs: 300,
          wasCompleted: true,
          timestamp: DateTime.utc(2026, 6, 20),
        ),
      );

      // 8. Activity
      await db.into(db.activities).insert(
        ActivitiesCompanion.insert(
          title: 'Mantenimiento del Timón',
          activityTime: DateTime.utc(2026, 6, 22, 14, 0),
          isCompleted: const Value(false),
        ),
      );

      // 9. Alarm
      await db.into(db.alarms).insert(
        AlarmsCompanion.insert(
          title: 'Guardia Nocturna',
          hour: 22,
          minute: 0,
          repeatDays: '1,2,3,4,5',
          isActive: const Value(true),
        ),
      );
    }

    test('Full JSON export structure and metadata', () async {
      await seedTestData();

      final jsonStr = await backupService.exportDatabaseToJson(db);
      expect(jsonStr.isNotEmpty, isTrue);

      final Map<String, dynamic> data = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(data['version'], equals(1));
      expect(data['exportedAt'], isNotNull);
      expect(data['tables'], isA<Map<String, dynamic>>());

      final tables = data['tables'] as Map<String, dynamic>;
      expect(tables['userProfiles'], hasLength(1));
      expect(tables['balances'], hasLength(1));
      expect(tables['categories'], hasLength(1));
      expect(tables['transactions'], hasLength(1));
      expect(tables['savingsGoals'], hasLength(1));
      expect(tables['savingsAllocations'], hasLength(1));
      expect(tables['monthlyBudgets'], hasLength(1));
      expect(tables['diaryEntries'], hasLength(1));
      expect(tables['focusSessions'], hasLength(1));
      expect(tables['activities'], hasLength(1));
      expect(tables['alarms'], hasLength(1));

      final profile = (tables['userProfiles'] as List).first as Map<String, dynamic>;
      expect(profile['fullName'], equals('Capitán Nemo'));
    });

    test('CSV export output format and headers', () async {
      await seedTestData();

      final csv = await backupService.exportTransactionsToCsv(db);
      final lines = csv.trim().split('\n');

      expect(lines.first, equals('id,date,type,category,amount,payment_method,description'));
      expect(lines.length, equals(2));

      final record = lines[1];
      expect(record, contains('expense'));
      expect(record, contains('Suministros'));
      expect(record, contains('50.00'));
      expect(record, contains('cash'));
      expect(record, contains('Víveres de alta mar'));
    });

    test('Factory reset clears all database tables', () async {
      await seedTestData();

      await backupService.factoryResetDatabase(db);

      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.balances).get(), isEmpty);
      expect(await db.select(db.categories).get(), isEmpty);
      expect(await db.select(db.transactions).get(), isEmpty);
      expect(await db.select(db.savingsGoals).get(), isEmpty);
      expect(await db.select(db.savingsAllocations).get(), isEmpty);
      expect(await db.select(db.monthlyBudgets).get(), isEmpty);
      expect(await db.select(db.diaryEntries).get(), isEmpty);
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.activities).get(), isEmpty);
      expect(await db.select(db.alarms).get(), isEmpty);
    });

    test('JSON import restores data correctly after factory reset', () async {
      await seedTestData();
      final backupJson = await backupService.exportDatabaseToJson(db);

      // Clear the DB
      await backupService.factoryResetDatabase(db);
      expect(await db.select(db.userProfiles).get(), isEmpty);

      // Restore from backup
      final result = await backupService.importDatabaseFromJson(db, backupJson);
      expect(result, isTrue);

      final profile = await db.userProfileDao.getUserProfile();
      expect(profile, isNotNull);
      expect(profile!.fullName, equals('Capitán Nemo'));
      expect(profile.age, equals(45));

      final balance = await db.balanceDao.getBalances();
      expect(balance.cashBalance, equals(250.0));
      expect(balance.cardBalance, equals(1200.0));
      expect(balance.stormLimit, equals(800.0));

      final txs = await db.transactionDao.getTransactions();
      expect(txs, hasLength(1));
      expect(txs.first.amount, equals(50.0));

      final goals = await db.savingsDao.getGoals();
      expect(goals, hasLength(1));
      expect(goals.first.name, equals('Nuevo Sextante'));

      final allocations = await db.savingsDao.getAllocations();
      expect(allocations, hasLength(1));
      expect(allocations.first.amount, equals(100.0));

      final diaries = await db.select(db.diaryEntries).get();
      expect(diaries, hasLength(1));
      expect(diaries.first.mood, equals('calm'));
    });

    test('Save backup and CSV to file writes to document directory', () async {
      final backupPath = await backupService.saveBackupToFile('{"test": true}');
      expect(File(backupPath).existsSync(), isTrue);

      final csvPath = await backupService.saveCsvToFile('id,date\n1,2026-06-20');
      expect(File(csvPath).existsSync(), isTrue);
    });
  });
}
