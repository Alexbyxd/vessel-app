# Design: Soft Tock Android Views

## Technical Approach

Replace the counter-app scaffold with a feature-first MVVM Flutter application. The existing Drift database (10 tables, 9 DAOs) stays untouched except for adding an `Alarms` table + `AlarmDao` and bumping `schemaVersion` to 2 with migration. Each feature module owns its view, view-model (Riverpod `Notifier`), and repository adapter. `go_router` handles declarative routing with a `ShellRoute` wrapping the `SalomonBottomBar`.

## Architecture Decisions

### 1. Folder Structure — Feature-First under `lib/`

```
lib/
├── app/               # App entry, router, theme
├── core/              # Shared providers (db, alarm service)
├── features/
│   ├── onboarding/    # view/ viewmodel/
│   ├── dashboard/
│   ├── finance/
│   ├── focus/
│   ├── diary/
│   └── calendar/
└── database/          # Existing — add Alarms table + AlarmDao
```

**Rationale:** Maps 1:1 to spec capabilities. Each feature is independently testable and owns its UI + state.

### 2. Alarm Persistence — Dedicated Drift Table

Add `Alarms` table (`id`, `title`, `hour`, `minute`, `repeatDays` as comma-separated ints, `soundAsset`, `isActive` bool, `alarmPluginId` int nullable). `AlarmDao` syncs rows with the `alarm` plugin's runtime IDs.

**Rationale:** The `alarm` plugin loses scheduled alarms on app reinstall. A Drift table is the source of truth; on boot the `AlarmService` re-schedules from DB. This resolves the spec risk.

### 3. Theme Integration — ShadcnApp wrapping Material 3

Use `ShadcnApp` as the root widget with a custom `ColorScheme.fromSeed(seedColor: Color(0xFF9C3F59))` + tertiary `Color(0xFF2A6767)`. `shadcn_flutter` components inherit the palette; Material fallback widgets use the same `ThemeData`.

**Rationale:** Single source of truth for colors; avoids styling conflicts flagged in exploration.

### 4. Router — GoRouter with ShellRoute

```
/onboarding          → OnboardingScreen (initial if no UserProfile)
/                    → ShellRoute (SalomonBottomBar)
  /home              → DashboardScreen
  /finance           → FinanceScreen
  /focus             → FocusScreen
  /diary             → DiaryScreen
  /calendar          → CalendarScreen
```

`redirect` guard checks `UserProfileDao.getUserProfile()` — null sends to `/onboarding`.

### 5. Provider Architecture — Riverpod Notifiers + DB Providers

```
dbProvider           → Provider<AppDatabase> (singleton)
alarmServiceProvider → Provider<AlarmService>
// Per-feature:
dashboardVmProvider  → AsyncNotifierProvider<DashboardVm, DashboardState>
financeVmProvider    → AsyncNotifierProvider<FinanceVm, FinanceState>
focusVmProvider      → NotifierProvider<FocusVm, FocusState>  (sync timer)
diaryVmProvider      → AsyncNotifierProvider<DiaryVm, DiaryState>
calendarVmProvider   → AsyncNotifierProvider<CalendarVm, CalendarState>
onboardingVmProvider → NotifierProvider<OnboardingVm, OnboardingState>
```

## Data Flow

```
┌─────────────┐    watch/read    ┌──────────────┐   DAO calls   ┌───────────┐
│  View (UI)  │ ◄──────────────► │  ViewModel   │ ────────────► │  Drift DB │
│  StatelessW │                  │  (Notifier)  │               │  (SQLite) │
└─────────────┘                  └──────┬───────┘               └───────────┘
                                        │
                                        │ AlarmService
                                        ▼
                                 ┌──────────────┐
                                 │ alarm plugin  │
                                 │ (platform ch) │
                                 └──────────────┘
```

## File Changes

| Action | Path | Purpose |
|--------|------|---------|
| Modify | `pubspec.yaml` | Add 9 dependencies |
| Modify | `lib/main.dart` | ProviderScope, ShadcnApp, router |
| Modify | `lib/database/database.dart` | Add Alarms table, AlarmDao, schema v2 |
| Create | `lib/database/daos/alarm_dao.dart` | CRUD + watch for alarms |
| Create | `lib/app/router.dart` | GoRouter config with redirect |
| Create | `lib/app/theme.dart` | ColorScheme, ShadcnTheme tokens |
| Create | `lib/core/providers.dart` | dbProvider, alarmServiceProvider |
| Create | `lib/core/alarm_service.dart` | Wraps `alarm` plugin + AlarmDao |
| Create | `lib/features/onboarding/view/` | Wizard screens |
| Create | `lib/features/onboarding/viewmodel/` | OnboardingVm |
| Create | `lib/features/dashboard/view/` | Paz Mental gauge, summary |
| Create | `lib/features/dashboard/viewmodel/` | DashboardVm |
| Create | `lib/features/finance/view/` | Balances, transactions, goals |
| Create | `lib/features/finance/viewmodel/` | FinanceVm |
| Create | `lib/features/focus/view/` | Timer UI, history |
| Create | `lib/features/focus/viewmodel/` | FocusVm (tick via Timer) |
| Create | `lib/features/diary/view/` | Entry list, editor |
| Create | `lib/features/diary/viewmodel/` | DiaryVm |
| Create | `lib/features/calendar/view/` | Calendar grid, day detail |
| Create | `lib/features/calendar/viewmodel/` | CalendarVm |
| Create | `lib/features/shared/widgets/` | SalomonShell, reusable cards |
| Modify | `android/app/src/main/AndroidManifest.xml` | Alarm permissions |

## Interfaces / Contracts

```dart
// Core service contract
abstract class IAlarmService {
  Future<void> scheduleAlarm(Alarm alarm);
  Future<void> cancelAlarm(int alarmId);
  Future<void> rescheduleAll();
}

// ViewModel contract example (all follow same pattern)
abstract class IDashboardVm {
  Future<DashboardState> build(); // initial load
  Future<void> refresh();
}

// State classes (immutable, per feature)
class DashboardState {
  final double pazMentalScore; // 0-100 weighted
  final List<Transaction> todayTransactions;
  final List<Activity> todayActivities;
  final FocusSession? lastSession;
}
```

## Testing Strategy

| Layer | Tool | What |
|-------|------|------|
| ViewModel | `flutter_test` + `mockito` | Mock DAOs, verify state transitions |
| DAO | `drift` in-memory DB | Verify queries, constraints, migrations |
| AlarmService | Mock `alarm` plugin | Verify schedule/cancel/reschedule logic |
| Widget | `flutter_test` + `ProviderScope.overrides` | Pump screens with mock VMs |
| Integration | `integration_test` | Onboarding → Dashboard flow |

## Open Questions

1. **Shadcn + GoRouter compatibility** — `ShadcnApp` doesn't expose `router`/`routerConfig`. May need `ShadcnApp.router()` or wrapping `MaterialApp.router` inside Shadcn theme. Needs spike during apply.
2. **Alarm sound assets** — Spec mentions background sound but no assets are provided. Use a default system notification sound as fallback?
