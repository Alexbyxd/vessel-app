## Exploration: header-redesign

### Current State
Currently, each of the five main screens (Dashboard, Finance, Focus, Diary, and Calendar) defines its own transparent `AppBar` with a pink-colored title (`0xFF9C3F59`). The overall screen background is light pink/grey (`0xFFFFF5F7` or `0xFFFCF9F8`).
The `SalomonShell` floating navigation bar uses a fixed active item background color of pink (`0xFF9C3F59`), regardless of the section the user is currently viewing.

### Affected Areas
- `lib/features/shared/widgets/section_header.dart` (New file) — Custom reusable header widget implementing `PreferredSizeWidget`.
- `lib/features/dashboard/view/dashboard_screen.dart` — Replace transparent AppBar with pink-themed `SectionHeader`.
- `lib/features/finance/view/finance_screen.dart` — Replace transparent AppBar with teal-themed `SectionHeader`.
- `lib/features/focus/view/focus_screen.dart` — Replace transparent AppBar with pink-themed `SectionHeader`.
- `lib/features/diary/view/diary_screen.dart` — Replace transparent AppBar with teal-themed `SectionHeader` supporting a bottom `TabBar`.
- `lib/features/calendar/view/calendar_screen.dart` — Replace transparent AppBar with pink-themed `SectionHeader`.
- `lib/features/shared/widgets/salomon_shell.dart` — Update active navigation tab background colors to match active section (Pink for tabs 0, 2, 4; Teal for tabs 1, 3).

### Approaches
1. **Approach 1: Single Reusable Widget with Theme Parameters (Recommended)** — Implement a unified `SectionHeader` widget that accepts `isTealTheme` (or a custom theme enum), title text, options to show a left circular settings/back button, and an optional `bottom` widget (for tab bars).
   - Pros: Maintains DRY principles, encapsulates glassmorphic style for circular buttons, and handles safe areas consistently across all screens.
   - Cons: Must support an optional `bottom` widget and dynamic height calculation to accommodate the tab bar in `DiaryScreen`.
   - Effort: Medium

2. **Approach 2: Hardcoded Section AppBars** — Build separate app bars or headers directly in each section's view file.
   - Pros: Simple to implement within each screen without parameter logic.
   - Cons: Heavy code duplication for the circular glassmorphic buttons, dark gradients, and font settings; high risk of visual inconsistency.
   - Effort: Medium

### Recommendation
Use **Approach 1**. A reusable, parameterized `SectionHeader` ensures visual consistency across all five main screens and makes future theme or layout updates easier. We will implement it with a preferred height of 64dp (plus any optional bottom widget height) and wrap the background in a dark `LinearGradient` (Pink: `[Color(0xFF3B151E), Color(0xFF9C3F59)]` vs Teal: `[Color(0xFF102E2E), Color(0xFF2A6767)]`). The left circular button will use a sleek glassmorphic container (`Colors.white.withOpacity(0.12)` color, `Border.all` outline) with a centered icon.

In `SalomonShell`, we will add a helper method to map `currentIndex` to the section color (`0xFF2A6767` for index 1, 3; `0xFF9C3F59` for others) and pass it dynamically as the active item's background decoration.

### Risks
- **SafeArea/Status Bar Height**: Solid headers require precise safe area handling to avoid background bleed or status bar overlap.
- **Diary TabBar Integration**: The custom header must extend its height to correctly house the tab bar when a `bottom` widget is provided.
- **GoRouter Syncing**: Active colors in `SalomonShell` must accurately reflect the top-level section when viewing nested sub-routes.

### Ready for Proposal
Yes. The requirements are clear, and the target files are identified. The proposal can outline the interface of the new `SectionHeader` and the precise modifications to the screens and navigation bar.
