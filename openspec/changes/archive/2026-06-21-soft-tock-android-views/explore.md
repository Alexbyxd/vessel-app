## Exploration: Soft Tock Android Views in Flutter

### Current State
The project is a Flutter application. The database layer is already implemented in [database.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/database.dart) using Drift (SQLite), containing all 10 tables (`UserProfiles`, `Balances`, `Activities`, `Categories`, `Transactions`, `FocusSessions`, `MonthlyBudgets`, `DiaryEntries`, `SavingsGoals`, `SavingsAllocations`). The data access objects (DAOs) are implemented in the [daos/](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/database/daos/) folder. The entry point [main.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/main.dart) currently sets up a default Flutter Counter app with minor syntax issues (e.g. static member access shortcuts `.fromSeed` and `.center`). The Stitch project "Soft Tock Aesthetic Hub" contains several mobile views matching a "kawaii-professional" design system (tactile-minimalist, using a strawberry pink and seafoam green palette with rounded components).

### Affected Areas
- [pubspec.yaml](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/pubspec.yaml) — Add all requested dependencies (state management, routing, navigation, icons, animations, dialogs, alarms, shimmer, theme).
- [main.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/main.dart) — Update to initialize dependencies (Riverpod ProviderScope, GoRouter, alarms) and fix default code syntax issues.

### Approaches
1. **Clean Feature-First MVVM Architecture (Recommended)** — Group codebase into feature folders under `lib/features/` (e.g., `dashboard/`, `planner/`, `finance/`, `diary/`, `focus/`, `shared/`). Use `flutter_riverpod` for state management, `go_router` for navigation, and `salomon_bottom_bar` for bottom navigation. Combine `shadcn_flutter` styling with custom theme definitions for the design system.
   - Pros: Highly maintainable, decoupled features, testable, maps perfectly to the existing repository/DAO layer.
   - Cons: Slightly higher boilerplate for initial routing and provider setups.
   - Effort: Medium

2. **Monolithic Flat Structure** — Place all screens in `lib/screens/` and view-models in `lib/viewmodels/`. Use basic `Navigator` and simple `setState` / `ChangeNotifier` state management.
   - Pros: Faster to set up for a single developer.
   - Cons: Hard to maintain, poor separation of concerns, violates strict TDD and MVVM conventions.
   - Effort: Low

### Recommendation
Use Approach 1 (Clean Feature-First MVVM Architecture). This matches the project context of [config.yaml](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/openspec/config.yaml) ("Conventions follow separation of concerns with MVVM and repository patterns") and satisfies the `strict_tdd` constraint by enabling mockable, unit-testable view models.

### Risks
- **Theme integration**: `shadcn_flutter` uses a specific styling philosophy which must be combined with the customized Material 3 theme to render correct colors (`#9c3f59` primary pink, `#2a6767` seafoam teal).
- **Alarm plugin compatibility**: The `alarm` or `android_alarm_manager_plus` library requires platform-specific Android setup (AndroidManifest.xml, permissions) which could cause runtime issues if not properly documented in the build system.
- **TDD compliance**: `strict_tdd: true` requires writing unit/widget tests for the new UI views and controllers before implementing them, which demands clear view-model interfaces.

### Ready for Proposal
Yes — The codebase is well-prepared, the database tables/DAOs cover all requested features (Diary, Focus, Finance, Activities), and the required libraries are compatible. The orchestrator should proceed to define the implementation proposal.
