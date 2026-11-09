# Proposal: Header Redesign

## Intent
Redesign the headers across the five main screens (Dashboard, Finance, Focus, Diary, Calendar) to replace inconsistent transparent AppBars with a cohesive, reusable, parameterized gradient header (`SectionHeader`). Update the SalomonShell bottom navigation active tab backgrounds to visually match the active section's color theme (Pink or Teal) to improve design consistency.

## Scope

### In Scope
- Create `SectionHeader` widget (`PreferredSizeWidget`) with gradient background, customizable title, left glassmorphic circular action button, and optional bottom widget.
- Replace transparent AppBars on Dashboard, Focus, and Calendar with pink-gradient `SectionHeader`.
- Replace transparent AppBars on Finance and Diary with teal-gradient `SectionHeader` (Diary screen to use the bottom widget parameter for its `TabBar`).
- Update `SalomonShell` active tab colors dynamically (Pink for tabs 0, 2, 4; Teal for tabs 1, 3).

### Out of Scope
- Customizing themes/colors beyond Pink (`0xFF9C3F59`) and Teal (`0xFF2A6767`) headers.
- Modifying overall screens' inner layout structure or adding new pages.
- Changing app routing logic.

## Capabilities

### New Capabilities
- None

### Modified Capabilities
- dashboard-view: Replacing transparent AppBar with pink-themed gradient header.
- finance-tracker-view: Replacing transparent AppBar with teal-themed gradient header.
- focus-timer-view: Replacing transparent AppBar with pink-themed gradient header.
- personal-diary-view: Replacing transparent AppBar with teal-themed gradient header supporting TabBar integration.
- calendar-activities-view: Replacing transparent AppBar with pink-themed gradient header.

## Approach
Create a single reusable widget `SectionHeader` extending `PreferredSizeWidget`. It will accept:
- `title` (String)
- `isTealTheme` (bool)
- `showSettingsOrBack` (bool)
- `bottom` (PreferredSizeWidget?, for TabBar integration)

Background will render a `LinearGradient` depending on the theme parameter:
- Pink gradient: `[Color(0xFF3B151E), Color(0xFF9C3F59)]`
- Teal gradient: `[Color(0xFF102E2E), Color(0xFF2A6767)]`

In `SalomonShell`, map `currentIndex` to the section color (`0xFF2A6767` for index 1, 3; `0xFF9C3F59` for others) and apply to active item background decoration.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/shared/widgets/section_header.dart` | New | Parameterized reusable header widget |
| `lib/features/dashboard/view/dashboard_screen.dart` | Modified | Replace transparent AppBar with pink `SectionHeader` |
| `lib/features/finance/view/finance_screen.dart` | Modified | Replace transparent AppBar with teal `SectionHeader` |
| `lib/features/focus/view/focus_screen.dart` | Modified | Replace transparent AppBar with pink `SectionHeader` |
| `lib/features/diary/view/diary_screen.dart` | Modified | Replace transparent AppBar with teal `SectionHeader` with `TabBar` |
| `lib/features/calendar/view/calendar_screen.dart` | Modified | Replace transparent AppBar with pink `SectionHeader` |
| `lib/features/shared/widgets/salomon_shell.dart` | Modified | Dynamic active tab background colors (Pink/Teal) |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|------------|
| Status bar bleed / overlapping | Med | Handle `SafeArea` or status bar padding inside `SectionHeader` dynamically |
| Diary TabBar layout overflow | Med | Compute `preferredSize` height as `64.0 + (bottom?.preferredSize.height ?? 0.0)` |
| SalomonShell route mismatches | Low | Explicitly sync index with the current router location path |

## Rollback Plan
Run `git checkout -- <modified-files>` and delete `lib/features/shared/widgets/section_header.dart` to restore the original transparent AppBar setup.

## Dependencies
- None

## Success Criteria
- [ ] Application builds without compilation errors or linter warnings.
- [ ] Reusable `SectionHeader` renders with pink/teal gradients based on the screen's theme.
- [ ] Circular left button renders with glassmorphic styling (`Colors.white.withOpacity(0.12)` background).
- [ ] Diary screen TabBar renders correctly inside `SectionHeader` without height layout issues.
- [ ] `SalomonShell` active item decoration changes background color to match active tab's section (Pink/Teal).
