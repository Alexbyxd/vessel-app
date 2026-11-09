# Proposal: Database Design and Schema Modeling

## Intent

Implement a local, type-safe SQLite database using Drift ORM to store data for all six application modules. This ensures data persistence, structural integrity, and reactive UI updates.

## Scope

### In Scope
- Setup Drift ORM with a generated database file.
- Define tables for user profile, balances, activities, categories, transactions, budgets, goals, allocations, diary, and focus sessions.
- Implement database helper/connection configuration.
- Write migrations and schema tests wrapper boilerplate.

### Out of Scope
- UI components, view models, or business logic unrelated to data storage.
- External cloud synchronization or backup services.

## Capabilities

### New Capabilities
- `db-sqlite-schema`: Core Drift ORM connection, configuration, and migrations setup.
- `user-profile`: Table `user_profile` (singleton) to store user name, age, and birthday.
- `balance-tracking`: Table `balances` and dynamic balance management helper.
- `activities-calendar`: Table `activities` for daily calendar events.
- `expense-income-control`: Tables `categories` and `transactions` to log expenses and incomes.
- `savings-goals-allocations`: Tables `savings_goals` and `savings_allocations` for target tracking.
- `mental-peace-budget`: Table `monthly_budgets` and peace score helper.
- `personal-diary`: Table `diary_entries` with mood correlation fields.
- `focus-sessions-tracker`: Table `focus_sessions` for focus timer history.

### Modified Capabilities
None

## Approach

- **Drift ORM**: Use Dart schema definitions, generate code via `build_runner`.
- **Date Format**: Store dates as ISO8601 `TEXT` for SQLite compatibility and query convenience.
- **Dynamic Updates**: Manage balance updates in the repository layer using database transactions.
- **Singleton Pattern**: Restrict `user_profile` table to a single row to store the sole user's profile details.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `pubspec.yaml` | Modified | Add Drift and build_runner dependencies. |
| `lib/database/` | New | Directory for database schema, DAOs, and connection logic. |
| `lib/models/` | New | Directory for domain model classes. |
| `lib/main.dart` | Modified | Initialize database and inject into widget tree. |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Code generation drift | Medium | Enforce schema tests and compile-time check validation. |
| Race conditions in balance updates | Low | Execute balance and transaction updates within an ORM transaction. |
| SQLite missing foreign keys | Low | Explicitly enable foreign keys inside Drift connection configuration. |

## Rollback Plan

- Remove the added Drift dependencies from `pubspec.yaml`.
- Revert schema modifications and delete the `lib/database/` directory.

## Dependencies

- Dart SDK `^3.12.2`
- `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`
- `drift_dev`, `build_runner` (development dependencies)

## Success Criteria

- [ ] Successful compilation after running `build_runner`.
- [ ] Database helper compiles without errors.
- [ ] All tables are successfully generated with correct schema structure.
- [ ] User profile table schema includes full name, age, and birthday.
