## Exploration: Database design and schema modeling for a Flutter SQLite database

### Current State
The project is a fresh Flutter template. The only source file is `lib/main.dart`, which contains standard counter boilerplate. No SQLite or local storage packages are added to `pubspec.yaml`, and no database, helper, or model classes exist. The application requires local SQLite persistence for six modules: Activities, Expense Control, Savings Goals, Mental Peace, Personal Diary, and Concentration.

### Affected Areas
- `pubspec.yaml` — Needs database-related dependencies (e.g., `drift`, `sqlite3_flutter_libs`, `path_provider`, etc.) and dev dependencies (`drift_dev`, `build_runner`).
- `lib/database/` — New directory to host the database connection, schema definition, and helper/DAO classes.
- `lib/models/` — New directory containing Dart model representations of the domain entities.
- `lib/main.dart` — Needs configuration to initialize the database at startup and inject it into the widget tree.

### Approaches

1. **Drift ORM (formerly Moor)** — A reactive, type-safe SQLite library for Flutter and Dart. It uses code generation to construct safe Dart APIs from database schemas, provides built-in migration helpers, and reactive Stream queries for UI updates.
   - Pros:
     - Full type safety for queries, inserts, and updates.
     - Out-of-the-box support for database migrations.
     - Automatic UI updates using streams (reactive).
     - Standard and widely adopted in the Flutter community.
   - Cons:
     - Requires code generation (`build_runner`), adding development build steps.
     - Higher initial learning curve than raw SQL.
   - Effort: Medium

2. **sqflite (Raw SQL)** — The default SQLite plugin for Flutter. It requires writing SQL queries as raw strings and manually mapping maps to Dart objects.
   - Pros:
     - No code generation required.
     - Simple, direct interaction with SQLite.
     - Lightweight with minimal overhead.
   - Cons:
     - No type safety at compile time (errors in queries only caught at runtime).
     - Manual migrations are error-prone and tedious to implement.
     - No native reactive streams; UI updates must be managed manually with state management.
   - Effort: High (due to boilerplate for models, mapping, migrations, and manually syncing state)

### Recommendation
We recommend **Drift ORM**. The application requires six different sections (many with relationships, such as transactions pointing to categories and accounts, and allocations pointing to savings goals). Manual schema modeling, query mapping, and database migrations for this complexity using raw `sqflite` would result in high boilerplate and risk of runtime crashes. Drift's compile-time validation, automatic migration helpers, and reactive query streams align perfectly with clean architectural principles.

#### Proposed Relational Schema Design
SQLite stores dates as ISO8601 strings (`TEXT`) or Unix milliseconds (`INTEGER`). For simplicity and query readability, we will store dates and timestamps as ISO8601 `TEXT`.

```mermaid
erDiagram
    ACCOUNTS {
        int id PK
        text name
        text type
        real balance
        text created_at
        text updated_at
    }
    CATEGORIES {
        int id PK
        text name
        text type
        text icon
        int color
        text created_at
        text updated_at
    }
    TRANSACTIONS {
        int id PK
        int category_id FK
        int account_id FK
        real amount
        text type
        text description
        text transaction_date
        text created_at
        text updated_at
    }
    SAVINGS_GOALS {
        int id PK
        text title
        real target_amount
        real current_amount
        text target_date
        int color
        text icon
        text created_at
        text updated_at
    }
    GOAL_ALLOCATIONS {
        int id PK
        int goal_id FK
        int account_id FK
        real amount
        text allocation_date
        text notes
        text created_at
        text updated_at
    }
    MONTHLY_BUDGETS {
        int id PK
        text month UK
        real limit_amount
        text created_at
        text updated_at
    }
    DIARY_ENTRIES {
        int id PK
        text entry_date
        text title
        text content
        text mood
        int color
        text created_at
        text updated_at
    }
    ACTIVITIES {
        int id PK
        text title
        text description
        text start_time
        text end_time
        text place
        int color
        text icon
        text created_at
        text updated_at
    }
    FOCUS_SESSIONS {
        int id PK
        int duration_minutes
        int completed
        text session_date
        text notes
        text created_at
    }

    TRANSACTIONS }|--|| CATEGORIES : "categorized under"
    TRANSACTIONS }|--|| ACCOUNTS : "drawn from / credited to"
    GOAL_ALLOCATIONS }|--|| SAVINGS_GOALS : "allocates to"
    GOAL_ALLOCATIONS }|--|| ACCOUNTS : "source account"
```

1. **Actividades (Activities)**
   - `activities`: Stores calendar entries. Starts, ends, colors, and icons are configurable.
2. **Control de Gastos (Expense Control)**
   - `accounts`: Represents Cash or Card balances (extensible for multiple wallets/cards).
   - `categories`: User-defined expense/income categories with custom icons and colors.
   - `transactions`: Records individual movements. An expense reduces the balance of the linked `account_id`, while an income increases it.
3. **Metas de Ahorro (Savings Goals)**
   - `savings_goals`: Stores the target details.
   - `goal_allocations`: Tracks moving money from an `accounts.id` to a `savings_goals.id`. This provides auditing for transfers and avoids manual drift.
4. **Paz Mental (Mental Peace)**
   - `monthly_budgets`: Holds a spending budget limit (e.g. 500 Bs) for a given month (e.g., '2026-06').
   - *Calculation strategy*: The Mental Peace score is computed dynamically at the logic layer: `Paz Mental % = (Limit + Incomes - Expenses) / Limit * 100`. This keeps the database normalized and prevents sync drift.
5. **Diario Personal (Personal Diary)**
   - `diary_entries`: Stores pages of the user's journal. Added custom fields for `mood` (mood tracker) and `color` to allow the user to theme pages.
6. **Concentración (Concentration)**
   - *Active timer state*: Kept in-memory.
   - `focus_sessions`: Persistent session records of study history (duration, date, completion status, notes) to track stats and reward systems.

### Risks
- **SQLite Single Writer Limit**: SQLite does not support parallel writes. Under high write load, operations block. (Low risk for a single-user Flutter app).
- **Schema Drift & Migrations**: Adding tables later requires structured migrations. Using Drift mitigates this by providing schema verification tests and migration utilities.
- **Relational Integrity**: Foreign keys must be explicitly enabled in SQLite using `PRAGMA foreign_keys = ON;` on connection. Drift handles this automatically, but raw sqflite requires manual initialization.

### Ready for Proposal
Yes — The database requirements and schema modeling are fully analyzed. We are ready to propose the implementation plan, adding Drift to the project, and setting up the entities.
