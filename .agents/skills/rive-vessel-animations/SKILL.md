---
name: rive-vessel-animations
description: "Trigger: rive, riv, rive animation, vessel animation, velero animation, sailboat animation. Add or integrate Rive runtime animations matching the vessel/velero nautical theme with premium, complex motion design."
license: Apache-2.0
metadata:
  author: "gentle-orchestrator"
  version: "1.0"
---

# Rive Vessel Animations

## Activation Contract

Load this skill when:
- Adding **Rive** (`rive`) as a dependency to the Flutter project.
- Creating, importing, or refactoring `.riv` animation files for the vessel/nautical theme.
- Writing code that loads, plays, or controls Rive animations, state machines, or artboards.
- Reviewing or improving existing animation quality to "premium" / "complex" level.
- Themes: vessel, velero, sailboat, nautical, maritime, ocean, waves, compass.

## Hard Rules

1. **Rive asset path**: All `.riv` files MUST go under `assets/rive/` and MUST be declared in `pubspec.yaml` under `flutter > assets`.
2. **Design system colors**: Rive animations MUST use the Soft Tock palette:
   - Primary: `#9C3F59` (pink) — accent, CTAs, active elements
   - Tertiary: `#2A6767` (teal) — success, nature, calming elements
   - Surface: `#FCF9F8` (warm white) — backgrounds
   - On-surface: `#1C1B1B` (near black) — text
   - Outline: `#877275` (muted mauve) — subtle strokes
3. **State machines preferred**: Use Rive State Machines over simple linear animations whenever an animation has branching logic (idle -> active -> complete).
4. **Do NOT inline Rive files**: `rive` assets must be bundled, not fetched at runtime from URLs.
5. **Performance**: Never load more than 2 Rive animations simultaneously on mobile. Dispose `RiveAnimationController` in `State.dispose()`.
6. **No motion without intent**: Every animation must serve a UX purpose — feedback, navigation, loading, celebration, or state transition. No decorative-only animations that degrade performance.

## Decision Gates

| Situation | Action |
|-----------|--------|
| Linear loop (loading spinner, wave ambient) | Use `RiveAnimation.asset()` with `fit` + `animations` param |
| Interactive animation (pull-to-refresh compass, drag sailboat) | Use `RiveAnimation.asset()` with `onInit` → `StateMachineController` |
| One-shot event (goal completed, confetti) | Use `RiveAnimation.asset()` with `onInit` → `LinearAnimationInstance` + `advance()` |
| Transition / screen change | Use `RiveAnimation.asset()` with `Artboard` + `StateMachineController` and inputs |

## Execution Steps

### Step 1: Add Rive dependency

Run `flutter pub add rive` — do NOT use the web CDN approach.

### Step 2: Place `.riv` files

```
assets/rive/
  vessel-boat-loading.riv       # Sailboat on waves — idle bobbing + sail raising
  vessel-compass-spinner.riv    # Compass radial sweep — infinite loop
  vessel-wave-transition.riv    # Wave curtain reveal — screen transition
  vessel-treasure-celebration.riv # Treasure chest burst — goal completion
  vessel-lighthouse.riv         # Lighthouse beacon sweep — attention signal
  vessel-anchor-bounce.riv      # Anchor bounce — error / empty state
```

### Step 3: Load and control animations

Use an `OnInitCallback` to grab controllers. NEVER load Rive without disposing.

```dart
import 'package:rive/rive.dart';

class VesselBoatLoading extends StatefulWidget {
  const VesselBoatLoading({super.key});
  @override
  State<VesselBoatLoading> createState() => _VesselBoatLoadingState();
}

class _VesselBoatLoadingState extends State<VesselBoatLoading> {
  Artboard? _artboard;
  StateMachineController? _stateMachine;
  SMIBool? _isCompleteInput;

  @override
  void dispose() {
    _stateMachine?.dispose();
    super.dispose();
  }

  Future<void> _onRiveInit(Artboard artboard) async {
    _stateMachine = StateMachineController.fromArtboard(artboard, 'State Machine 1');
    if (_stateMachine != null) {
      artboard.addController(_stateMachine!);
      _isCompleteInput = _stateMachine?.getBoolInput('isComplete');
    }
    setState(() => _artboard = artboard);
  }

  void markComplete() => _isCompleteInput?.value = true;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: RiveAnimation.asset(
        'assets/rive/vessel-boat-loading.riv',
        onInit: _onRiveInit,
        fit: BoxFit.contain,
      ),
    );
  }
}
```

### Step 4: Theme your Rive artboards

When creating or requesting `.riv` files:

- **Color palette**: Use Soft Tock primary (`#9C3F59`) for the sailboat hull, compass needle; tertiary (`#2A6767`) for water, waves, seaweed, nature elements; surface (`#FCF9F8`) for sails, clouds; outline (`#877275`) for ropes, anchors.
- **Style**: Rounded shapes, soft gradients, "kawaii-professional" aesthetic — cute but refined. No harsh angles.
- **Complexity markers**: Add at least 2 layered parallax elements per animation (e.g., foreground wave + midground boat + background clouds).
- **Motion curves**: Use ease-in-out for idle loops, spring-like bounces for interactions, smooth slow-out for transitions.
- **Nautical motifs**: Sailboat, compass, lighthouse, anchor, treasure chest, starfish, seagull, waves, clouds, sun, map, spyglass, rope, knot.

### Step 5: Integrate with existing patterns

- **Loading states**: Replace `CircularProgressIndicator` with `VesselBoatLoading` or `VesselCompassSpinner`.
- **Pull-to-refresh**: Replace `NauticalRefreshIndicator` compass icon with `VesselCompassSpinner.riv` for smoother rotation and needle wobble on release.
- **Goal progress**: Replace the `CustomPaint` waves in `NauticalSavingsProgress` with a Rive sailboat + water animation for richer parallax and boat tilt physics.
- **Screen transitions**: Replace `WaveCurtainClipper` math with `VesselWaveTransition.riv` state machine for cloth-like wave physics.
- **Celebrations**: Use `VesselTreasureCelebration.riv` instead of custom confetti particles for sparkle trails, chest open, and coin burst.

### Step 6: Premium animation checklist

Each animation SHOULD include:
- [ ] At least one **nested artboard** or bone-based rig for organic movement
- [ ] **State machine** with at least 2 states (idle + active) and 1 boolean/number input
- [ ] **Parallax** depth (foreground/midground/background layers moving at different speeds)
- [ ] **Soft shadows** on layered elements
- [ ] **Easing curves** — avoid linear motion; use cubic bezier or spring
- [ ] **Particle-like** secondary motion (sparkles, bubbles, stars, leaves)
- [ ] **Micro-interaction feedback** (button press ripple, hover scale, state change glow)

## Output Contract

Return:
- Exact `.riv` file paths added under `assets/rive/`.
- `pubspec.yaml` asset entries added.
- Dart widget class names and file paths for each integration.
- Whether State Machine, Linear Animation, or direct Artboard control was used.
- Any existing widget that was replaced or augmented.

## References

- `DESIGN.md` — Soft Tock design tokens and brand personality.
- `lib/app/theme.dart` — Primary (`#9C3F59`) and Tertiary (`#2A6767`) color constants.
- `lib/features/finance/widgets/nautical_savings_progress.dart` — Existing nautical animation (CustomPaint, target for Rive upgrade).
- `lib/features/finance/widgets/wave_curtain_transition.dart` — Wave transition (target for Rive upgrade).
- `lib/features/finance/widgets/nautical_refresh_indicator.dart` — Compass spinner (target for Rive upgrade).
