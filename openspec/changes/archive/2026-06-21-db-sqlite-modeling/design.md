# Design: SQLite Database Modeling (Drift ORM)

## Technical Approach
Implement a local SQLite database using [Drift](https://drift.simonbinder.eu/) (formerly Moor) to provide a type-safe, reactive database layer for the 6 application modules. We will model the database schema using Drift tables, enforce constraints at the database level, and use DAOs to encapsulate query logic and transactions.

## Architecture Decisions

| Option | Tradeoffs | Decision |
|:---|:---|:---|
| **ORM**: Drift (moor) | **Pros**: Type-safe, reactive streams, compile-time checks, code generation. **Cons**: Code generation overhead. | **Selected**. Drift is the standard for Flutter + SQLite. |
| **Singleton User Profile**: Check Constraint | **Pros**: Database-level enforcement of single row. **Cons**: Requires explicit handling on insert. | **Selected**. Define `id` as primary key with `id.equals(1)` check constraint, paired with insert/upsert checks. |
| **Date Storage**: ISO8601 text | **Pros**: Readable in SQLite viewer, timezone-safe. **Cons**: Larger storage size than int, requires conversion. | **Selected**. Use `TextColumn` mapped via custom type converter for automatic mapping to `DateTime`. |
| **Atomic Balances**: Repository vs DB Transaction | **Pros**: Repository has cleaner separation, but transactions are required to guarantee consistency. | **Selected**. DB transaction block in DAOs to atomically modify transactions/allocations and update `balances`. |

## Data Flow

### Transactions Flow
```
[Category] (1) ─── (N) [Transaction]
                            │
                            ▼ (Triggers inside Transaction Block)
                       [Balances] (card/cash balance updated)
```

### Savings Allocations Flow
```
[Savings Goal] (1) ─── (N) [Savings Allocation]
                                  │
                                  ▼ (Triggers inside Transaction Block)
                             [Balances] (deduct amount) ──→ [Savings Goal] (add to savedAmount)
```

## File Changes

| File | Action | Description |
|------|--------|-------------|
| `pubspec.yaml` | Modify | Add `drift`, `sqlite3_flutter_libs`, `path_provider`, `path` and dev dependencies `drift_dev`, `build_runner`. |
| `lib/database/database.dart` | Create | Contains the main database class, connection runner, and definitions for all tables. |
| `lib/database/daos/` | Create | Folder for modular DAOs (`UserProfileDao`, `BalanceDao`, `TransactionDao`, etc.) to isolate query logic. |
| `lib/main.dart` | Modify | Initialize database dependency injection. |

## Interfaces / Contracts

### Date Converter
```dart
class Iso8601DateTimeConverter extends TypeConverter<DateTime, String> {
  const Iso8601DateTimeConverter();
  @override
  DateTime fromSql(String fromDb) => DateTime.parse(fromDb);
  @override
  String toSql(DateTime value) => value.toIso8601String();
}
```

### Table Definitions (Key Schemes)
```dart
class UserProfiles extends Table {
  IntColumn get id => integer().check(id.equals(1))();
  TextColumn get fullName => text()();
  IntColumn get age => integer().check(age.isBiggerOrEqualValue(0))();
  TextColumn get birthday => text().map(const Iso8601DateTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

class Balances extends Table {
  IntColumn get id => integer().autoIncrement()();
  RealColumn get cashBalance => real().withDefault(const Constant(0.0))();
  RealColumn get cardBalance => real().withDefault(const Constant(0.0))();
}
```

### Atomic Transaction Interface
```dart
class TransactionDao extends DatabaseAccessor<AppDatabase> with _$TransactionDaoMixin {
  TransactionDao(AppDatabase db) : super(db);

  Future<void> createTransactionAndUpdateBalance(TransactionsCompanion entry) {
    return transaction(() async {
      await into(transactions).insert(entry);
      final currentBalance = await db.balanceDao.getBalances();
      final isCard = entry.paymentMethod.value == 'card';
      final isIncome = await db.categoryDao.isIncomeCategory(entry.categoryId.value);
      final modifier = isIncome ? entry.amount.value : -entry.amount.value;

      final updatedBalance = currentBalance.copyWith(
        cardBalance: isCard ? currentBalance.cardBalance + modifier : currentBalance.cardBalance,
        cashBalance: !isCard ? currentBalance.cashBalance + modifier : currentBalance.cashBalance,
      );
      await db.balanceDao.updateBalances(updatedBalance);
    });
  }
}
```

## Testing Strategy

| Layer | What to Test | Approach |
|-------|-------------|----------|
| Unit | Table validation check constraints | Test insert of `id != 1` in `UserProfiles` fails. Test negative ages/durations fail. |
| Integration | Schema Migrations | Drift schema verification tests to verify migrations. |
| Integration | DAO Transaction rollback | Attempt to insert a transaction with an invalid balance update, assert that database transaction rolls back and no table modifications persist. |

## Open Questions
- None.
