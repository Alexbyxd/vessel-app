# Proposal: Soft Tock Android Views

## Intent
Build the Android frontend views for the Soft Tock Aesthetic Hub in Flutter. This will connect the existing SQLite/Drift database layer to a tactile-minimalist, "kawaii-professional" user interface using a strawberry pink and seafoam teal color palette.

## Scope

### In Scope
- Setup wizard/onboarding to initialize user info and balances.
- Salomon bottom navigation with tabs: Home, Finance, Focus, Diary, Calendar.
- Dashboard as main entry point showing Paz Mental state and today's summary.
- Focus sessions timer with study/rest phases and visual avatar placeholder.
- Mood-tagged diary entries view.
- Finance tracker with cash/card balances, categories, savings goals, and transaction log.
- Calendar view displaying daily activities.
- Repetitive, background alarm scheduler.

### Out of Scope
- Pixel art avatar animations (to be implemented later).
- Dynamic data sync to a cloud service.

## Capabilities

### New Capabilities
- `user-onboarding`: Initial configuration wizard gathering user name, card, and cash balances.
- `dashboard-view`: Main screen displaying "Paz Mental" status gauge and today's summary.
- `finance-tracker-view`: Screen for balance management, category/transaction entry, and savings tracking.
- `focus-timer-view`: study/rest session timer interface with avatar placeholder.
- `personal-diary-view`: date-filtered diary writing logs with mood tagging.
- `calendar-activities-view`: Interactive calendar visualization and activity editor.
- `alarm-scheduler`: Repetitive background sound notifications using the 'alarm' package.

### Modified Capabilities
- None

## Approach
Implement a Feature-First MVVM Architecture under `lib/features/`. Use `flutter_riverpod` for state management, `go_router` for navigation, and `salomon_bottom_bar` for navigation. Design using `shadcn_flutter` styling integrated with custom Material 3 themes matching the design color codes (#9c3f59 and #2a6767). All views will have clean view-model contracts to respect `strict_tdd`.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `pubspec.yaml` | Modified | Add required UI, routing, and alarm libraries. |
| `lib/main.dart` | Modified | Initialize Providers, GoRouter, and Alarm services. |
| `lib/features/` | New | Feature modules (UI, ViewModels, Providers). |
| `android/` | Modified | Configure alarm permissions in AndroidManifest. |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Alarm permissions crash | Medium | Explicitly request Android exact alarms permission. |
| Shadcn / Material 3 styling conflict | Low | Define custom UI theme variables explicitly. |

## Rollback Plan
Revert code changes in git (`git reset --hard`) and demote pubspec dependencies using `flutter pub get`.

## Dependencies
- Flutter SDK ^3.12.2
- `alarm` plugin configuration for Android.

## Success Criteria
- [ ] Application compiles and runs on Android.
- [ ] User onboarding correctly populates database tables.
- [ ] Tabs navigate smoothly through Salomon Bottom Bar.
- [ ] Focus timer runs in background and alarms trigger.
