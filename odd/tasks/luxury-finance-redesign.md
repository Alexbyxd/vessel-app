# Feature: Luxury Finance Redesign

## Objective
Unify the visual language of the Finance module (`app/lib/features/finance/`) to match the Luxury Editorial & Tactile design system from `app/DESIGN.md` and the existing premium header style. Replace `WaveBalanceCard` with a physical luxury metal/vellum card aesthetic, harmonize transaction lists, goal archipelago cards, action buttons, filter chips, and bottom sheets.

## Scope & Constraints
- Retain exact color tokens from `app/DESIGN.md` (`#9C3F59`, `#536164`, `#2A6767`, `#FCFBF7`, `#F0E9D3`, `#1C1B1B`).
- Balance card: Physical luxury banking card aesthetic (embossed typography, gold/hairline border, chip/metal accent, tactile feel).
- Unified cards, buttons, lists, and modals with consistent radii (`24px-28px`), fine hairline borders (`#F0E9D3`), and ambient drop shadows.
- Keep all business logic and Riverpod state management intact.

## Tasks
- [x] Task 1: Refactor `WaveBalanceCard` into `LuxuryPhysicalBalanceCard` with luxury card layout, sub-balances (cash/card), and trend badges.
- [x] Task 2: Harmonize Quick Action buttons, segmented Tabs capsule, and Search bar in `finance_screen.dart`.
- [x] Task 3: Elevate Transaction Bitácora item rows and date headers in `transactions_bitacora_screen.dart` and `finance_screen.dart`.
- [x] Task 4: Redesign Goals Archipelago cards and savings progress indicators in `goals_archipelago_screen.dart` and `nautical_savings_progress.dart`.
- [x] Task 5: Refine Bottom Sheets (Add Transaction, Add Goal, Transfer, Adjust Balance) with clean editorial form fields, pill chips, and buttons.
- [x] Task 6: Run Flutter analyze / verify UI integration and compile checks. (Passed with 0 errors & 100% tests passing).
