import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vessel_app/database/database.dart';

class BackupService {
  final Future<Directory> Function()? documentsDirectoryProvider;

  BackupService({this.documentsDirectoryProvider});

  Future<Directory> _getDocsDir() async {
    return documentsDirectoryProvider != null
        ? await documentsDirectoryProvider!()
        : await getApplicationDocumentsDirectory();
  }

  /// Exports all database tables to a structured JSON string.
  Future<String> exportDatabaseToJson(AppDatabase db) async {
    final userProfiles = await db.select(db.userProfiles).get();
    final balances = await db.select(db.balances).get();
    final categories = await db.select(db.categories).get();
    final transactions = await db.select(db.transactions).get();
    final activities = await db.select(db.activities).get();
    final focusSessions = await db.select(db.focusSessions).get();
    final monthlyBudgets = await db.select(db.monthlyBudgets).get();
    final diaryEntries = await db.select(db.diaryEntries).get();
    final savingsGoals = await db.select(db.savingsGoals).get();
    final savingsAllocations = await db.select(db.savingsAllocations).get();
    final alarms = await db.select(db.alarms).get();

    final exportMap = <String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': {
        'userProfiles': userProfiles.map((e) => e.toJson()).toList(),
        'balances': balances.map((e) => e.toJson()).toList(),
        'categories': categories.map((e) => e.toJson()).toList(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'activities': activities.map((e) => e.toJson()).toList(),
        'focusSessions': focusSessions.map((e) => e.toJson()).toList(),
        'monthlyBudgets': monthlyBudgets.map((e) => e.toJson()).toList(),
        'diaryEntries': diaryEntries.map((e) => e.toJson()).toList(),
        'savingsGoals': savingsGoals.map((e) => e.toJson()).toList(),
        'savingsAllocations': savingsAllocations.map((e) => e.toJson()).toList(),
        'alarms': alarms.map((e) => e.toJson()).toList(),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(exportMap);
  }

  /// Imports and restores database from a JSON backup string atomically.
  Future<bool> importDatabaseFromJson(AppDatabase db, String jsonString) async {
    final dynamic decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('El formato JSON no es válido: se esperaba un objeto raíz.');
    }

    final tables = decoded['tables'];
    if (tables is! Map<String, dynamic>) {
      throw const FormatException('El archivo de respaldo no contiene la sección de tablas.');
    }

    await db.transaction(() async {
      // 1. Clear existing data in reverse foreign key order
      await db.delete(db.savingsAllocations).go();
      await db.delete(db.transactions).go();
      await db.delete(db.savingsGoals).go();
      await db.delete(db.categories).go();
      await db.delete(db.monthlyBudgets).go();
      await db.delete(db.focusSessions).go();
      await db.delete(db.diaryEntries).go();
      await db.delete(db.activities).go();
      await db.delete(db.alarms).go();
      await db.delete(db.balances).go();
      await db.delete(db.userProfiles).go();

      // 2. Restore tables in dependency order
      // UserProfiles
      if (tables['userProfiles'] is List) {
        for (final item in (tables['userProfiles'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.userProfiles).insert(UserProfile.fromJson(item));
          }
        }
      }

      // Balances
      if (tables['balances'] is List) {
        for (final item in (tables['balances'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.balances).insert(Balance.fromJson(item));
          }
        }
      }

      // Categories
      if (tables['categories'] is List) {
        for (final item in (tables['categories'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.categories).insert(Category.fromJson(item));
          }
        }
      }

      // SavingsGoals
      if (tables['savingsGoals'] is List) {
        for (final item in (tables['savingsGoals'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.savingsGoals).insert(SavingsGoal.fromJson(item));
          }
        }
      }

      // Transactions
      if (tables['transactions'] is List) {
        for (final item in (tables['transactions'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.transactions).insert(Transaction.fromJson(item));
          }
        }
      }

      // SavingsAllocations
      if (tables['savingsAllocations'] is List) {
        for (final item in (tables['savingsAllocations'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.savingsAllocations).insert(SavingsAllocation.fromJson(item));
          }
        }
      }

      // Activities
      if (tables['activities'] is List) {
        for (final item in (tables['activities'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.activities).insert(Activity.fromJson(item));
          }
        }
      }

      // FocusSessions
      if (tables['focusSessions'] is List) {
        for (final item in (tables['focusSessions'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.focusSessions).insert(FocusSession.fromJson(item));
          }
        }
      }

      // MonthlyBudgets
      if (tables['monthlyBudgets'] is List) {
        for (final item in (tables['monthlyBudgets'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.monthlyBudgets).insert(MonthlyBudget.fromJson(item));
          }
        }
      }

      // DiaryEntries
      if (tables['diaryEntries'] is List) {
        for (final item in (tables['diaryEntries'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.diaryEntries).insert(DiaryEntry.fromJson(item));
          }
        }
      }

      // Alarms
      if (tables['alarms'] is List) {
        for (final item in (tables['alarms'] as List)) {
          if (item is Map<String, dynamic>) {
            await db.into(db.alarms).insert(Alarm.fromJson(item));
          }
        }
      }
    });

    return true;
  }

  /// Exports all transactions to CSV formatted string.
  /// Headers: id,date,type,category,amount,payment_method,description
  Future<String> exportTransactionsToCsv(AppDatabase db) async {
    final transactions = await db.transactionDao.getTransactions();
    final categories = await db.categoryDao.getCategories();
    final categoryMap = {for (final c in categories) c.id: c.name};

    final buffer = StringBuffer();
    buffer.writeln('id,date,type,category,amount,payment_method,description');

    for (final tx in transactions) {
      final id = tx.id.toString();
      final date = tx.timestamp.toIso8601String();
      final type = tx.type;
      final categoryName = categoryMap[tx.categoryId] ?? 'Categoría #${tx.categoryId}';
      final amount = tx.amount.toStringAsFixed(2);
      final paymentMethod = tx.paymentMethod;
      final description = tx.description ?? '';

      final escapedCat = _escapeCsvField(categoryName);
      final escapedDesc = _escapeCsvField(description);

      buffer.writeln('$id,$date,$type,$escapedCat,$amount,$paymentMethod,$escapedDesc');
    }

    return buffer.toString();
  }

  String _escapeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n') || field.contains('\r')) {
      final escaped = field.replaceAll('"', '""');
      return '"$escaped"';
    }
    return field;
  }

  /// Computes size in bytes of the SQLite database on disk.
  Future<int> getDatabaseSize() async {
    try {
      final dir = await _getDocsDir();
      final dbFile = File(p.join(dir.path, 'app.db'));
      if (await dbFile.exists()) {
        return await dbFile.length();
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  /// Wipes all database tables in atomic transaction.
  Future<void> factoryResetDatabase(AppDatabase db) async {
    await db.transaction(() async {
      await db.delete(db.savingsAllocations).go();
      await db.delete(db.transactions).go();
      await db.delete(db.savingsGoals).go();
      await db.delete(db.categories).go();
      await db.delete(db.monthlyBudgets).go();
      await db.delete(db.focusSessions).go();
      await db.delete(db.diaryEntries).go();
      await db.delete(db.activities).go();
      await db.delete(db.alarms).go();
      await db.delete(db.balances).go();
      await db.delete(db.userProfiles).go();
    });
  }

  /// Saves backup json to document file and returns its path.
  Future<String> saveBackupToFile(String jsonString) async {
    final dir = await _getDocsDir();
    final now = DateTime.now();
    final dateStr = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final file = File(p.join(dir.path, 'backup_vessel_$dateStr.json'));
    await file.writeAsString(jsonString);
    return file.path;
  }

  /// Saves transactions csv to document file and returns its path.
  Future<String> saveCsvToFile(String csvString) async {
    final dir = await _getDocsDir();
    final now = DateTime.now();
    final dateStr = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final file = File(p.join(dir.path, 'transacciones_vessel_$dateStr.csv'));
    await file.writeAsString(csvString);
    return file.path;
  }
}

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService();
});
