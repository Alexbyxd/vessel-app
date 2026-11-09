# Tasks: Header Redesign

## Review Workload Forecast

| Field | Value |
|-------|-------|
| Estimated changed lines | 250-350 lines |
| 400-line budget risk | Low |
| Chained PRs recommended | No |
| Suggested split | Single PR |
| Delivery strategy | ask-on-risk |
| Chain strategy | pending |

Decision needed before apply: Yes
Chained PRs recommended: No
Chain strategy: pending
400-line budget risk: Low

### Suggested Work Units

| Unit | Goal | Likely PR | Notes |
|------|------|-----------|-------|
| 1 | Create SectionHeader, implement on 5 screens, update SalomonShell active colors | PR 1 | Single-PR delivery as the size is well within the 400-line budget |

## Phase 1: Foundation: SectionHeader widget

- [x] 1.1 Create reusable `SectionHeader` extending `PreferredSizeWidget` in [section_header.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/shared/widgets/section_header.dart).
- [x] 1.2 Implement parameterized gradients: Pink `[0xFF3B151E, 0xFF9C3F59]` and Teal `[0xFF102E2E, 0xFF2A6767]`.
- [x] 1.3 Implement glassmorphic circular action button using `Colors.white.withOpacity(0.12)` background.
- [x] 1.4 Handle preferred size height dynamically: `64.0 + (bottom?.preferredSize.height ?? 0.0)`.

## Phase 2: Implementation: Replace AppBars on 5 screens

- [x] 2.1 Replace standard `AppBar` with pink `SectionHeader` (title `'Paz Mental'`) in [dashboard_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/dashboard/view/dashboard_screen.dart).
- [x] 2.2 Replace standard `AppBar` with teal `SectionHeader` (title `'Gestor de Finanzas'`) in [finance_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/finance/view/finance_screen.dart).
- [x] 2.3 Replace standard `AppBar` with pink `SectionHeader` (title `'Focus Timer'`) in [focus_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/focus/view/focus_screen.dart).
- [x] 2.4 Replace standard `AppBar` with teal `SectionHeader` with `TabBar` bottom widget in [diary_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/diary/view/diary_screen.dart).
- [x] 2.5 Replace standard `AppBar` with pink `SectionHeader` (title `'Calendario de Actividades'`) in [calendar_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/calendar/view/calendar_screen.dart).

## Phase 3: Integration: Update SalomonShell active colors by index

- [x] 3.1 Update active item highlight color logic in [salomon_shell.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/shared/widgets/salomon_shell.dart) to map index to color: Pink `0xFF9C3F59` for [0, 2, 4], Teal `0xFF2A6767` for [1, 3].

## Phase 4: Testing: Run flutter test

- [x] 4.1 Write unit tests in [section_header_test.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/test/features/shared/widgets/section_header_test.dart) to verify preferredSize height and styling.
- [x] 4.2 Write widget tests in [salomon_shell_test.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/test/features/shared/widgets/salomon_shell_test.dart) to verify tab highlight colors.
- [x] 4.3 Execute widget and unit tests using `flutter test` to ensure all tests pass.

## Phase 5: Verification: run flutter analyze

- [x] 5.1 Run static analysis with `flutter analyze` to ensure clean code formatting and no warnings.
