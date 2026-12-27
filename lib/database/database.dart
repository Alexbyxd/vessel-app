import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/user_profile_dao.dart';
import 'daos/balance_dao.dart';
import 'daos/transaction_dao.dart';
import 'daos/savings_dao.dart';
import 'daos/activity_dao.dart';
import 'daos/category_dao.dart';
import 'daos/monthly_budget_dao.dart';
import 'daos/diary_entry_dao.dart';
import 'daos/focus_session_dao.dart';
import 'daos/alarm_dao.dart';
import 'daos/credit_entry_dao.dart';
import 'daos/owned_avatar_dao.dart';

part 'database.g.dart';

// Type converter for DateTime
class Iso8601DateTimeConverter extends TypeConverter<DateTime, String> {
  const Iso8601DateTimeConverter();

  @override
  DateTime fromSql(String fromDb) {
    return DateTime.parse(fromDb);
  }

  @override
  String toSql(DateTime value) {
    return value.toIso8601String();
  }
}

// 1. UserProfiles
class UserProfiles extends Table {
  IntColumn get id => integer().customConstraint('NOT NULL CHECK (id = 1)')();
  TextColumn get fullName => text()();
  IntColumn get age =>
      integer().customConstraint('NOT NULL CHECK (age >= 0)')();
  TextColumn get birthday => text().map(const Iso8601DateTimeConverter())();
  TextColumn get avatarJson => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// 2. Balances
class Balances extends Table {
  IntColumn get id => integer().customConstraint('NOT NULL CHECK (id = 1)')();
  RealColumn get cashBalance => real().withDefault(const Constant(0.0))();
  RealColumn get cardBalance => real().withDefault(const Constant(0.0))();
  RealColumn get stormLimit => real().nullable().withDefault(const Constant(1000.0))();

  @override
  Set<Column> get primaryKey => {id};
}

// 3. Activities
class Activities extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title =>
      text().customConstraint('NOT NULL CHECK (length(title) > 0)')();
  TextColumn get description => text().nullable()();
  TextColumn get activityTime => text()
      .map(const Iso8601DateTimeConverter())
      .customConstraint('NOT NULL CHECK (length(activity_time) > 0)')();
  TextColumn get location => text().nullable()();
  IntColumn get color => integer().nullable()();
  TextColumn get icon => text().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  TextColumn get alarmsJson => text().nullable()();
}

// 4. Categories
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name =>
      text().customConstraint('NOT NULL CHECK (length(name) > 0)')();
  IntColumn get color => integer().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get type => text().customConstraint(
    "NOT NULL CHECK (type IN ('expense', 'income'))",
  )();
}

// 5. Transactions
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  RealColumn get amount =>
      real().customConstraint('NOT NULL CHECK (amount > 0)')();
  TextColumn get type => text().customConstraint(
    "NOT NULL CHECK (type IN ('expense', 'income'))",
  )();
  TextColumn get description => text().nullable()();
  TextColumn get paymentMethod => text().customConstraint(
    "NOT NULL CHECK (payment_method IN ('cash', 'card'))",
  )();
  TextColumn get timestamp => text().map(const Iso8601DateTimeConverter())();
}

// 6. FocusSessions
class FocusSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get plannedDurationSecs => integer().customConstraint(
    'NOT NULL CHECK (planned_duration_secs >= 0)',
  )();
  IntColumn get actualDurationSecs => integer().customConstraint(
    'NOT NULL CHECK (actual_duration_secs >= 0)',
  )();
  IntColumn get restDurationSecs =>
      integer().customConstraint('NOT NULL CHECK (rest_duration_secs >= 0)')();
  BoolColumn get wasCompleted => boolean()();
  TextColumn get timestamp => text().map(const Iso8601DateTimeConverter())();
}

// 7. MonthlyBudgets
class MonthlyBudgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get limitAmount =>
      real().customConstraint('NOT NULL CHECK (limit_amount > 0)')();
  IntColumn get year => integer()();
  IntColumn get month => integer()();

  @override
  List<String> get customConstraints => ['UNIQUE (year, month)'];
}

// 8. DiaryEntries
class DiaryEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title =>
      text().customConstraint('NOT NULL CHECK (length(title) > 0)')();
  TextColumn get content =>
      text().customConstraint('NOT NULL CHECK (length(content) > 0)')();
  TextColumn get mood => text().customConstraint(
    "NOT NULL CHECK (mood IN ('happy', 'sad', 'neutral', 'stressed', 'anxious', 'calm'))",
  )();
  TextColumn get date => text().map(const Iso8601DateTimeConverter())();
}

// 9. SavingsGoals
class SavingsGoals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name =>
      text().customConstraint('NOT NULL CHECK (length(name) > 0)')();
  RealColumn get targetAmount =>
      real().customConstraint('NOT NULL CHECK (target_amount > 0)')();
  TextColumn get targetDate => text().map(const Iso8601DateTimeConverter())();
  RealColumn get savedAmount => real().withDefault(const Constant(0.0))();
}

// 10. SavingsAllocations
class SavingsAllocations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get goalId => integer().references(SavingsGoals, #id)();
  RealColumn get amount =>
      real().customConstraint('NOT NULL CHECK (amount > 0)')();
  TextColumn get sourceBalanceType => text().customConstraint(
    "NOT NULL CHECK (source_balance_type IN ('cash', 'card'))",
  )();
  TextColumn get timestamp => text().map(const Iso8601DateTimeConverter())();
}

// 11. Alarms
class Alarms extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  TextColumn get repeatDays => text()();
  TextColumn get soundAsset => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get alarmPluginId => integer().nullable()();
}

// 12. CreditEntries
class CreditEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount <> 0)')();
  TextColumn get reason =>
      text().customConstraint('NOT NULL CHECK (length(reason) > 0)')();
  TextColumn get sourceKey => text().customConstraint(
        'NOT NULL UNIQUE CHECK (length(source_key) > 0)',
      )();
  TextColumn get createdAt => text().map(const Iso8601DateTimeConverter())();
}

// 13. OwnedAvatarItems
class OwnedAvatarItems extends Table {
  TextColumn get itemId => text()();
  TextColumn get unlockedAt => text().map(const Iso8601DateTimeConverter())();

  @override
  Set<Column> get primaryKey => {itemId};
}

@DriftDatabase(
  tables: [
    UserProfiles,
    Balances,
    Activities,
    Categories,
    Transactions,
    FocusSessions,
    MonthlyBudgets,
    DiaryEntries,
    SavingsGoals,
    SavingsAllocations,
    Alarms,
    CreditEntries,
    OwnedAvatarItems,
  ],
  daos: [
    UserProfileDao,
    BalanceDao,
    TransactionDao,
    SavingsDao,
    ActivityDao,
    CategoryDao,
    MonthlyBudgetDao,
    DiaryEntryDao,
    FocusSessionDao,
    AlarmDao,
    CreditEntryDao,
    OwnedAvatarDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(alarms);
          }
          if (from < 3) {
            await m.addColumn(balances, balances.stormLimit);
          }
          if (from < 4) {
            await m.addColumn(activities, activities.isCompleted);
          }
          if (from < 5) {
            await m.addColumn(activities, activities.alarmsJson);
          }
          if (from < 6) {
            await m.addColumn(userProfiles, userProfiles.avatarJson);
            await m.createTable(creditEntries);
            await m.createTable(ownedAvatarItems);
          }
        },
      );

  // Patrón Drift esperado: los DAO se exponen como late final fields que
  // sobrescriben los getters generados en _$AppDatabase. No remover.
  @override
  // ignore: overridden_fields
  late final UserProfileDao userProfileDao = UserProfileDao(this);
  @override
  // ignore: overridden_fields
  late final BalanceDao balanceDao = BalanceDao(this);
  @override
  // ignore: overridden_fields
  late final TransactionDao transactionDao = TransactionDao(this);
  @override
  // ignore: overridden_fields
  late final SavingsDao savingsDao = SavingsDao(this);
  @override
  // ignore: overridden_fields
  late final ActivityDao activityDao = ActivityDao(this);
  @override
  // ignore: overridden_fields
  late final CategoryDao categoryDao = CategoryDao(this);
  @override
  // ignore: overridden_fields
  late final MonthlyBudgetDao monthlyBudgetDao = MonthlyBudgetDao(this);
  @override
  // ignore: overridden_fields
  late final DiaryEntryDao diaryEntryDao = DiaryEntryDao(this);
  @override
  // ignore: overridden_fields
  late final FocusSessionDao focusSessionDao = FocusSessionDao(this);
  @override
  // ignore: overridden_fields
  late final AlarmDao alarmDao = AlarmDao(this);
  @override
  // ignore: overridden_fields
  late final CreditEntryDao creditEntryDao = CreditEntryDao(this);
  @override
  // ignore: overridden_fields
  late final OwnedAvatarDao ownedAvatarDao = OwnedAvatarDao(this);
}

// SQLite connection runner
LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'app.db'));
    return NativeDatabase.createInBackground(file);
  });
}
