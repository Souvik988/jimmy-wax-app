# JIMMY WAX UI system

Why this exists: the app "looked generic" because its values were chosen screen by screen. This document turns the look into rules that can be measured, so a new screen inherits good proportions instead of inventing them. Everything below is implemented in `lib/core/theme/` and `lib/core/ui/`.

## The rules, and the science behind them

### 1. Colour: the 60-30-10 rule
A balanced palette splits visual weight roughly 60 % dominant, 30 % secondary, 10 % accent. Too much accent flattens hierarchy because nothing stands out when everything is gold.

| Share | Role | JIMMY WAX | Tokens |
| --- | --- | --- | --- |
| 60 % | Canvas | leather photo + espresso | `espresso`, `night`, backdrop |
| 30 % | Surfaces and text | cards, sheets, inputs, cream text | `surface`, `elevated`, `softSurface`, `text`, `muted` |
| 10 % | Accent | gold: **one primary action per view**, selection, status | `gold`, `warmGold`, `champagne` |

How the code enforces it: repeated actions ("Add" on every card) use the outline weight (`GoldButton(outline: true)`); gold fills are for the page's primary action and for success feedback (an outline button turns gold for 1.4 s after a real add). Decorative rings (category and benefit circles) are 1.2 px hairlines at 60 % gold, not 1.5 px solid.

### 2. Spacing: a 4-point grid with an 8-point rhythm
Layout on multiples of 4 makes edges align and gives every gap a reason. Tokens: `AppSpacing` 4 · 8 · 12 · 16 · 20 · 24 · 32 · 40.
* Screen gutter 16; card padding 12; gap inside a group 4–8; between groups 16; between sections 32 (`SectionHeading` adds it).
* Gestalt proximity: things that belong together sit closer (name → detail 4, detail → price 8) than things that do not (price → action 12).
* Stray values (2, 3, 5, 6, 7, 9, 10, 14, 15, 18) were snapped onto the grid.

### 3. Type: a seven-step scale
Sizes 12 · 14 · 16 · 18 · 20 · 24 · 32 on a ~1.2 ratio from a 16 sp body. Nothing under 12 sp. Line height falls as size grows (body 1.5 → display 1.15). Serif only for display/headline. Prices use tabular figures so columns align. Tokens: `AppType` + the theme `textTheme`.

### 4. Shape: four radii and concentric corners
Radii 8 · 12 · 16 · 24 plus pill. A nested shape's radius is the outer radius minus the gap between them (`AppRadius.inner`), which keeps curves parallel instead of pinched.

### 5. Proportion: derive size from content, never from a magic number
* Product tile: image is a 1:1 square (≈ 60 % of the card), info block ≈ 40 %. Height is *computed* (`ProductTile.extentFor`) from the image width plus the measured text lines, so there is no dead band (the old cards used a fixed height and a `Spacer`).
* Home best-seller row shows two cards plus a visible sliver of the third (width = (screen − 28) / 2.15), the standard "peek" affordance for horizontal scroll.
* First fold: a hero should not push the primary content below the fold. The Categories hero went from 1.4 : 1 to 1.6 : 1 (29 % → 25 % of a 800 dp screen).

### 6. Ergonomics: Fitts's law and touch targets
Minimum 44 dp (iOS HIG) / 48 dp (Material) hit areas. Chips are 44, compact buttons 44, primary 52–56, the wishlist heart is a 40 px disc in a 48 px target.

### 7. Contrast: WCAG 2.2 AA
Body text ≥ 4.5 : 1, large text ≥ 3 : 1. `subtle` was 3.9 : 1 on card surfaces (fail); it is now `#9A8F84`, ≥ 4.5 : 1.

### 8. Lighting: one light source
The scene is lit from the top, slightly left. Every raised surface (`AppSurface.decoration`) uses the same three cues: a top-lit gradient, a hairline border brighter than the fill, and a two-layer shadow (tight contact shadow + soft ambient shadow) falling downward. Two tiers: `raised` (cards, rows) and `overlay` (sheets). Gold is the only emissive colour (it may glow); nothing else does. Product images get a soft base shade that seats them in the card.

### 9. Hierarchy: Hick's law
One primary action per view and one action per card. Secondary actions are text or outline. The fewer equal-weight choices on screen, the faster the decision.

## Audit: before → after (measured on the code)

| Metric | Before | After |
| --- | --- | --- |
| Distinct font sizes | 21 (9, 10, 11, 12, 12.5, 13, 14, 15, 16, 17, 18, 19, 20, 23, 24, 26, 28, 29, 30, 32, 34) | 7 (12 · 14 · 16 · 18 · 20 · 24 · 32) |
| Smallest text | 9 sp (benefit labels), 10 sp (card detail) | 12 sp |
| Distinct corner radii | 12+ (4, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 30) | 4 + pill |
| Off-grid spacers/insets | 101 values snapped (62 spacers, 39 insets) | 0 off the 4-pt grid |
| Product cards | two different layouts, fixed height + `Spacer` gap | one `ProductTile`, content-derived height |
| Muted text contrast on cards | 3.9 : 1 | ≥ 4.5 : 1 |
| Gold-filled buttons per product row | 3 (one per card) | 0 (outline, gold on success) |
| Chip height | 40 | 44 |

## How to build a new screen
1. Use `Theme.of(context).textTheme` or `AppType.*`; never write a literal `fontSize`.
2. Use `AppSpacing.*`; never write a literal gap.
3. Use `AppRadius.r8/r12/r16/r24`; for a nested shape use `AppRadius.inner`.
4. Wrap a raised box in `SurfaceCard` (or `AppSurface.decoration`).
5. Ask: which single action is primary here? Only that one is a filled gold button.
6. Derive sizes from content or the grid; if you reach for a magic number, add a token.
