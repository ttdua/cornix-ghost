## 1. Pure effect maths and settings

Blocked by: none

- [x] 1.1 Add `KeyGlow` (hold-time level, fade, ripple delay and strength, activity test) with unit tests
- [x] 1.2 Add `ripples` and `keyColorMode` to `Settings` with defaults and persistence tests
- [x] 1.3 Add `ownLayer` to `ResolvedKey`/`LayerResolver` and a transparent-key resolution test

## 2. Press state and ripple routing

Blocked by: 1

- [x] 2.1 Extend `KeyPressState` with press/release times, release level and capped pulses
- [x] 2.2 Make `GhostModel.setPressed` record times with its clock and route ripple pulses to keys within reach only when Ripples is on
- [x] 2.3 Tests: one-position notification, pulse timing, reach, cap, Ripples off, reset on layout change

## 3. Key cap and glow drawing

Blocked by: 1, 2

- [x] 3.1 Redraw `KeyView` as a dark cap with border and layer tint, no tint on transparent keys
- [x] 3.2 Replace `PressHighlight` with `KeyGlowView` (bloom, shadow, fade, ripple), paused when inactive
- [x] 3.3 Apply the colour mode (layer colours, rainbow by position) and held-layer-key target colour

## 4. Effect menu

Blocked by: 1

- [x] 4.1 ~~Add the "LAYER n" badge and status dot~~ dropped by the user's decision; the centre layer name over the keys is removed too
- [x] 4.2 Add Ripples and Colour Mode items to the Appearance menu

## 5. Verification

Blocked by: 3, 4

- [x] 5.1 `swift build` with zero warnings and `swift test` green
- [x] 5.2 Record `footprint` and CPU at idle and during a burst of fast typing; compare by hand with both reference images (by-hand check done by the user on the real Cornix: looks fine; footprint 22 MB and idle CPU about 4 % equal to `main` were measured earlier; no burst-typing numbers were recorded)
