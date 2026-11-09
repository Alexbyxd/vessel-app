---
name: Soft Tock
colors:
  surface: '#fcf9f8'
  surface-dim: '#dcd9d9'
  surface-bright: '#fcf9f8'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f6f3f2'
  surface-container: '#f0eded'
  surface-container-high: '#eae7e7'
  surface-container-highest: '#e5e2e1'
  on-surface: '#1c1b1b'
  on-surface-variant: '#544245'
  inverse-surface: '#313030'
  inverse-on-surface: '#f3f0ef'
  outline: '#877275'
  outline-variant: '#dac0c4'
  surface-tint: '#9c3f59'
  primary: '#9c3f59'
  on-primary: '#ffffff'
  primary-container: '#ff8eaa'
  on-primary-container: '#79233e'
  inverse-primary: '#ffb1c2'
  secondary: '#536164'
  on-secondary: '#ffffff'
  secondary-container: '#d6e5e9'
  on-secondary-container: '#59676b'
  tertiary: '#2a6767'
  on-tertiary: '#ffffff'
  tertiary-container: '#7fbbba'
  on-tertiary-container: '#004c4c'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#ffd9df'
  primary-fixed-dim: '#ffb1c2'
  on-primary-fixed: '#3f0018'
  on-primary-fixed-variant: '#7d2742'
  secondary-fixed: '#d6e5e9'
  secondary-fixed-dim: '#bac9cd'
  on-secondary-fixed: '#101e21'
  on-secondary-fixed-variant: '#3c494d'
  tertiary-fixed: '#b1eeed'
  tertiary-fixed-dim: '#95d1d1'
  on-tertiary-fixed: '#002020'
  on-tertiary-fixed-variant: '#074f4f'
  background: '#fcf9f8'
  on-background: '#1c1b1b'
  surface-variant: '#e5e2e1'
typography:
  display-time:
    fontFamily: Plus Jakarta Sans
    fontSize: 80px
    fontWeight: '800'
    lineHeight: 88px
    letterSpacing: -0.04em
  headline-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 32px
    fontWeight: '700'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Plus Jakarta Sans
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 36px
  headline-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
  body-lg:
    fontFamily: Plus Jakarta Sans
    fontSize: 18px
    fontWeight: '500'
    lineHeight: 28px
  body-md:
    fontFamily: Plus Jakarta Sans
    fontSize: 16px
    fontWeight: '500'
    lineHeight: 24px
  label-sm:
    fontFamily: Plus Jakarta Sans
    fontSize: 12px
    fontWeight: '700'
    lineHeight: 16px
    letterSpacing: 0.05em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 8px
  container-padding: 24px
  stack-gap: 16px
  element-gap: 12px
  section-margin: 40px
---

## Brand & Style
The brand personality is **Luxury Editorial & Tactile**—a blend of high-end editorial sophistication with warm, tactile micro-interactions. It transforms everyday financial and personal tracking into an elevated, calm, and premium ritual.

The design style utilizes **Warm Minimalist Surfaces, Hairline Accents, and Ambient Depth**. It leverages generous whitespace, refined typography (editorial serif accents paired with Plus Jakarta Sans), ultra-fine borders (`#F0E9D3` / `#DAC0C4` with low opacity), and floating card elevations with soft ambient tinting.

## Colors
The palette is strictly anchored in the Soft Tock definition:

- **Primary (`#9C3F59` / Berry Wine):** Primary actions, luxury badges, active state highlights, and subtle accent glows.
- **Secondary (`#536164` / Slate):** Supporting copy, secondary icons, and muted structural accents.
- **Tertiary (`#2A6767` / Deep Nautical Teal):** Positive balance confirmations, luxury header badges, and wealth metrics.
- **Surface Canvas (`#FCF9F8` / `#FCFBF7`):** Warm, calming luxury canvas background replacing stark pure white backgrounds.
- **Borders & Dividers (`#F0E9D3` / `#DAC0C4`):** 1px hairline subtle borders giving an editorial paper-and-vellum finish.

## Typography
- **Headlines & Editorial Titles:** Serif / Plus Jakarta Sans Bold with tight tracking (`letter-spacing: -0.02em` to `-0.04em`) and high contrast.
- **Section & Category Labels:** `Plus Jakarta Sans`, 11-13px, weight 600-700 with uppercase micro-tracking (`letter-spacing: 0.05em`).
- **Body & Numerical Values:** `Plus Jakarta Sans`, weight 500-600, high legibility.

## Elevation & Depth
- **Depth 1 (Luxury Cards):** `BoxShadow(color: Color(0x0F2A6767), blurRadius: 24, offset: Offset(0, 8))` on pure `#FFFFFF` or `#F6F3F2` containers with a `1px` border (`#F0E9D3`).
- **Depth 2 (Floating Action / Key Metrics):** `BoxShadow(color: Color(0x209C3F59), blurRadius: 16, offset: Offset(0, 6))`.
- **Interactive Feedback:** Pressed cards and buttons scale smoothly (`0.98`) with haptic-like responsiveness.

## Shapes & Radii
- **Micro-elements / Chips / Badges:** Full pill (`radius: 999px`) or `12px` rounded rectangles.
- **Inputs & Action Buttons:** `16px` smooth corners.
- **Cards & Data Containers:** `24px` to `28px` corner radius.
- **Sheets & Modal Drawers:** `28px` to `32px` top corner radius.

## Components Specification

### Luxury Header
Features warm surface backdrop (`#FCFBF7`), hairline bottom border (`#F0E9D3`), subtle wave shader/canvas animation with dual-tint opacity (`#2A6767` and `#9C3F59`), circular tinted icon avatar (`#2A6767` 10% opacity), editorial greeting, and floating search bar.

### Balance & Metric Cards
Frosted or warm clean surface containers with fine borders, animated wave or glass indicators, high-contrast typography for currency amounts, and rounded sub-metric pills.

### Action Buttons & Tabs
Segmented tabs formatted as unified capsules without chunky borders. Primary buttons use rich berry wine (`#9C3F59`) or deep teal (`#2A6767`) with soft colored drop shadows.

### Modals & Bottom Sheets
Sliding drawer with `28px` radius, subtle top handle bar, segmented pill toggles, and clean grid selector for categories.