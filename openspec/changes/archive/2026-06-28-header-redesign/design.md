# Design: Header Redesign

## Technical Approach

We will replace individual transparent `AppBar` widgets in the 5 main screens with a reusable, parameterized `SectionHeader` widget. This widget extends `PreferredSizeWidget` and features a dark gradient background tailored to each section's theme (Pink for Dashboard, Focus, Calendar; Teal for Finance, Diary). Additionally, `SalomonShell` active tab background colors will dynamically match these section themes (Pink for tabs 0, 2, 4; Teal for tabs 1, 3).

## Architecture Decisions

### Decision: Header Component Strategy

| Option | Tradeoffs | Decision |
| :--- | :--- | :--- |
| **Reusable widget with parameters** | **+** Enforces DRY; consistent glassmorphic styling and padding; easy global maintenance.<br>**-** Needs flexible size and bottom slots for custom integrations (e.g. TabBar). | **Selected**. Custom widget `SectionHeader` supporting title, theme colors, left action button, and custom `bottom` widgets. |
| **Hardcoded AppBars per screen** | **+** Quick local overrides per screen.<br>**-** Heavy code duplication; high risk of visual drift. | Rejected |

### Decision: SalomonShell Active Accent Customization

| Option | Tradeoffs | Decision |
| :--- | :--- | :--- |
| **Dynamic Color mapping by index** | **+** Minimal overhead; direct alignment with screens.<br>**-** Highly coupled to index ordering. | **Selected**. Map active item index directly to colors inside `SalomonShell` to instantly match the active screen theme. |

## Data Flow

```
   [User Navigates] 
          │
          ▼
   [SalomonShell] ──(Sets active index)──► [Tab Highlight Color (Pink/Teal)]
          │
          ▼
    [Screen View] ──(Injects params)─────► [SectionHeader] ──► [Gradient & TabBar Render]
```

## File Changes

| File | Action | Description |
| :--- | :--- | :--- |
| [section_header.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/shared/widgets/section_header.dart) | Create | New reusable header widget (`PreferredSizeWidget`). |
| [dashboard_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/dashboard/view/dashboard_screen.dart) | Modify | Replace standard `AppBar` with pink `SectionHeader` (`title: 'Paz Mental'`). |
| [finance_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/finance/view/finance_screen.dart) | Modify | Replace standard `AppBar` with teal `SectionHeader` (`title: 'Gestor de Finanzas'`). |
| [focus_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/focus/view/focus_screen.dart) | Modify | Replace standard `AppBar` with pink `SectionHeader` (`title: 'Focus Timer'`). |
| [diary_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/diary/view/diary_screen.dart) | Modify | Replace standard `AppBar` with teal `SectionHeader` (`title: 'Bitácora de Viaje'`), housing the `TabBar` in its `bottom` slot. |
| [calendar_screen.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/calendar/view/calendar_screen.dart) | Modify | Replace standard `AppBar` with pink `SectionHeader` (`title: 'Calendario de Actividades'`). |
| [salomon_shell.dart](file:///run/media/alexbyxd/Nuevo%20vol1/Sam/app/lib/features/shared/widgets/salomon_shell.dart) | Modify | Dynamically color the active tab background based on active index (Pink for 0,2,4; Teal for 1,3). |

## Interfaces / Contracts

```dart
class SectionHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isTealTheme;
  final bool showSettingsOrBack;
  final PreferredSizeWidget? bottom;

  const SectionHeader({
    super.key,
    required this.title,
    this.isTealTheme = false,
    this.showSettingsOrBack = true,
    this.bottom,
  });

  @override
  Size get preferredSize => Size.fromHeight(64.0 + (bottom?.preferredSize.height ?? 0.0));
}
```

## Testing Strategy

| Layer | What to Test | Approach |
| :--- | :--- | :--- |
| **Unit** | `SectionHeader` dimensions | Verify `preferredSize` calculation with and without `bottom` widgets. |
| **Widget** | UI styling & properties | Ensure gradient colors match the `isTealTheme` flag, text shows the correct title, and glassmorphic button is rendered with `0.12` opacity. |
| **Widget** | Bottom navigation coloring | Verify `SalomonShell` active item active background is `#9C3F59` for indices 0, 2, 4 and `#2A6767` for indices 1, 3. |

## Migration / Rollout

No migration required. This is a purely visual frontend refactoring.

## Open Questions

None.
