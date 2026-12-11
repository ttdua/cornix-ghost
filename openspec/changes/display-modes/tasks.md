## 1. Pure display rules and settings

Blocked by: none

- [ ] 1.1 Add `DisplayMode` cases (`fullLayout`, `onlyOffBase`, `lightShow`, `lightShowLayers`, `hud`), titles, `usesBaseGhost`/`usesDim`, and the `showBaseGhost` / `dimOnBase` settings with migration (`panel` → `fullLayout`, unknown → default) in `Settings.swift`
- [ ] 1.2 Add `DisplayPolicy.capLevel` (the cap-level table, peek/edit forcing) and `OverlayOpacity.value` (edit/hover/peek precedence) as pure functions, with per-mode table tests
- [ ] 1.3 Add `DisplayMode.next` cycling for the shortcut, with tests

## 2. Any-key-held signal

Blocked by: none

- [ ] 2.1 Add `KeyActivity` to `GhostModel`, changing only on the empty/non-empty edges of the pressed set, with tests (first press, second key, last release, reset)

## 3. Board rendering

Blocked by: 1, 2

- [ ] 3.1 Remove `GlassPanel` from `GhostView` and `EffectsViews`; draw only caps and glow
- [ ] 3.2 Split `KeyBoardView` into a cap layer driven by the cap level (0.25 s ease-in-out) and the glow layer drawn always; extract `KeyView.tint(for:)` and test the tint and `KC_TRNS` rule
- [ ] 3.3 Apply the overlay opacity (0.15 s animation) in `GhostView` and `HUDView`; HUD-in-edit and peek behaviour per spec

## 4. Pointer hover

Blocked by: 1, 2, 3

- [ ] 4.1 Add `isPointerOver` to `GhostModel` and `HoverMonitor` (global `mouseMoved` monitor installed only while the panel is on screen and not editing, publishing on change only), wired in `OverlayController`
- [ ] 4.2 Test `HoverMonitor` with an injected event source and rect: publishes only on a flip, removed when editing or hidden

## 5. Menu, shortcut and persistence

Blocked by: 1, 3, 4

- [ ] 5.1 Display menu: five modes, `Show base layer ghost` and `Dim on base layer` items enabled per mode (`AppDelegate.swift`, menu helper with test)
- [ ] 5.2 `nextDisplayMode` shortcut and `Hotkey.swift` detail text; HUD/board placement independence tests
- [ ] 5.3 Update README, `docs/design.md` display mode wording

## 6. Verification by hand

Blocked by: 3, 4, 5

- [ ] 6.1 `swift build` zero warnings, `swift test` passes, build the app
- [ ] 6.2 Check each mode against `light-show-layers.png` on the Cornix; report footprint, idle CPU and CPU while moving the pointer in each mode
