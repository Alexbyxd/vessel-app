# Tasks: SQLite Database Modeling (Drift ORM)

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 700 - 850 lines |
| 400-line budget risk | Low |
| Chained PRs | No |
| Suggested split | None (Local implementation) |
| Delivery strategy | single-pr |
| Chain strategy | size-exception |

Decision needed before apply: No
Chained PRs recommended: No
Chain strategy: size-exception
400-line budget risk: Low

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | Infrastructure & Tables | PR 1 | Add dependencies, connection, 10 table definitions |
| 2 | DAOs & Transactions | PR 2 | Core query logic, atomic update transactions |
| 3 | Wiring & Verification | PR 3 | DI in main.dart, unit and integration tests |

## Phase 1: Infrastructure / Foundation
- [x] 1.1 Add drift, sqlite3_flutter_libs, path_provider, path, drift_dev, and build_runner to [pubspec.yaml](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/pubspec.yaml).
- [x] 1.2 Implement type converter `Iso8601DateTimeConverter` in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).
- [x] 1.3 Create SQLite connection runner (`LazyDatabase`) in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).

## Phase 2: Core Table Definitions
- [x] 2.1 Define `UserProfiles` table with singleton check constraint (`id = 1`) in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).
- [x] 2.2 Define `Balances` table with cash and card columns defaulting to `0.0` in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).
- [x] 2.3 Define `Categories` and `Activities` tables with non-empty validation check constraints in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).
- [x] 2.4 Define `Transactions` (positive amount, foreign key) and `FocusSessions` (non-negative durations) tables in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).
- [x] 2.5 Define `MonthlyBudgets` (unique limits), `DiaryEntries` (mood check constraint), `SavingsGoals` and `SavingsAllocations` tables in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart).
- [x] 2.6 Run `build_runner` to generate the matching database bindings in `lib/database/database.g.dart`.

## Phase 3: DAOs and Transaction logic
- [x] 3.1 Implement [user_profile_dao.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/daos/user_profile_dao.dart) and [balance_dao.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/daos/balance_dao.dart) with basic query methods.
- [x] 3.2 Implement [transaction_dao.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/daos/transaction_dao.dart) with `createTransactionAndUpdateBalance` atomic block.
- [x] 3.3 Implement [savings_dao.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/daos/savings_dao.dart) with atomic `createAllocationAndUpdateBalances` logic.
- [x] 3.4 Create DAOs for calendar events, category filters, budgets, and diary entries in `lib/database/daos/`.

## Phase 4: Main app initialization
- [x] 4.1 Update [main.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/main.dart) to initialize `AppDatabase` singleton on startup.

## Phase 5: Verification / Tests
- [x] 5.1 Write unit tests in [database_test.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/test/database_test.dart) checking `UserProfiles` singleton and `FocusSessions` non-negative constraints.
- [x] 5.2 Write transaction tests in [database_test.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/test/database_test.dart) verifying rollback on failed savings allocation (insufficient balance).

## Phase 6: Documentation and Cleanup
- [x] 6.1 Verify code formatting and confirm build generation compile without warnings.
- [x] 6.2 Add schema configuration overview to `README.md`.
