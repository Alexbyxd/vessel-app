# Tasks: Soft Tock Android Views

## Review Workload Forecast

| Metric | Value |
|--------|-------|
| Delivery | Local only — no PRs, no push |
| Chain strategy | N/A |
| Decision needed before apply | No |
| Estimated files | ~22 create/modify |
| Risk level | Medium (Shadcn+GoRouter compat spike) |

---

## Phase 1 — Foundation

- [x] 1.1 Modify `pubspec.yaml` to add dependencies (`shadcn_flutter`, `salomon_bottom_bar`, `flutter_animate`, `awesome_dialog`, `top_snackbar_flutter`, `alarm`, `shimmer`, `go_router`, `flutter_riverpod`, `ming_cute_icons`) and run `flutter pub get`.
- [x] 1.2 Modify `lib/database/database.dart` to add `Alarms` table, include `AlarmDao`, bump `schemaVersion` to 2, and write the migration path.
- [x] 1.3 Create `lib/database/daos/alarm_dao.dart` with CRUD operations + `watchAllAlarms()` stream.
- [x] 1.4 Create `lib/core/providers.dart` containing `dbProvider` (singleton database) and `alarmServiceProvider`.
- [x] 1.5 Create `lib/core/alarm_service.dart` implementing `IAlarmService` wrapping the alarm plugin and sync.
- [x] 1.6 Create `lib/app/theme.dart` defining color schemes (primary, tertiary) and theme configurations.
- [x] 1.7 Modify `android/app/src/main/AndroidManifest.xml` to add `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, and `RECEIVE_BOOT_COMPLETED` permissions.

## Phase 2 — Features (parallel-safe, each independent)

- [x] 2.1 Create `lib/features/onboarding/viewmodel/onboarding_vm.dart`: `OnboardingVm` Notifier — wizard state, saves UserProfile via DAO.
- [x] 2.2 Create `lib/features/onboarding/view/onboarding_screen.dart`: Multi-step wizard UI with `flutter_animate` transitions.
- [x] 2.3 Create `lib/features/dashboard/viewmodel/dashboard_vm.dart`: `DashboardVm` AsyncNotifier — loads Paz Mental score, today's summary.
- [x] 2.4 Create `lib/features/dashboard/view/dashboard_screen.dart`: Gauge widget, summary cards with shimmer loading.
- [x] 2.5 Create `lib/features/finance/viewmodel/finance_vm.dart`: `FinanceVm` AsyncNotifier — balances, transactions, goals.
- [x] 2.6 Create `lib/features/finance/view/finance_screen.dart`: Balance display, transaction list, goal progress.
- [x] 2.7 Create `lib/features/focus/viewmodel/focus_vm.dart`: `FocusVm` Notifier — timer tick via `Timer.periodic`, history.
- [x] 2.8 Create `lib/features/focus/view/focus_screen.dart`: Circular timer UI, session history list.
- [x] 2.9 Create `lib/features/diary/viewmodel/diary_vm.dart`: `DiaryVm` AsyncNotifier — entry CRUD.
- [x] 2.10 Create `lib/features/diary/view/diary_screen.dart`: Entry list with FAB, editor dialog.
- [x] 2.11 Create `lib/features/calendar/viewmodel/calendar_vm.dart`: `CalendarVm` AsyncNotifier — events by date range.
- [x] 2.12 Create `lib/features/calendar/view/calendar_screen.dart`: Month grid, day detail panel.

## Phase 3 — Integration

- [x] 3.1 Create `lib/features/shared/widgets/salomon_shell.dart`: `ShellRoute` scaffold with `SalomonBottomBar` (5 tabs).
- [x] 3.2 Create `lib/app/router.dart`: GoRouter config — `/onboarding`, ShellRoute `/home /finance /focus /diary /calendar`, redirect guard.
- [x] 3.3 Modify `lib/main.dart`: Wrap with `ProviderScope`, use `ShadcnApp` (or `MaterialApp.router` + Shadcn theme), inject router.

## Phase 4 — Verification

- [x] 4.1 Run `flutter analyze` — zero errors.
- [x] 4.2 Run `flutter build apk --debug` — compiles successfully.
- [x] 4.3 Manual: Verify onboarding → dashboard redirect flow.

## Phase 5 — Cleanup

- [x] 5.1 Remove counter-app test (`test/widget_test.dart`) if still referencing old scaffold.
- [x] 5.2 Verify: No unused imports, `dart fix --apply`.
