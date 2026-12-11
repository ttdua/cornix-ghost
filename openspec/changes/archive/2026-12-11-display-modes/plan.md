# Display Modes Implementation Plan

> **Iteration 2 supersedes parts of this plan.** The original Contracts rows, Tasks 1–3 and the first Scenario → test list below record iteration 1. Where they mention `dimOnBase`, `usesDim`, `KeyActivity`, `anyKeyHeld`, the `.dim` menu item or cap levels 0.3 / 0.25 / 0.12, read the "Iteration 2" section at the end instead: those were removed, the cap level is only 0 or 1, and a lit key draws its own legend.

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Five display modes with Light Show + Off-Base Layers as the default, no panel chrome, and a whole-overlay hover fade to 0.1.

**Architecture:** Pure `DisplayPolicy.capLevel` and `OverlayOpacity.value` decide what is drawn; the board splits into a cap layer (driven by the level, animated 0.25 s) and an always-drawn glow layer. An event-driven `HoverMonitor` publishes `model.isPointerOver` on state flips only; `KeyActivity` publishes "any key held" on edges only.

**Tech Stack:** Swift 5 mode, SwiftUI + AppKit, Combine, Swift Testing (`swift test`). No dependencies.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `DisplayMode` | modified | `enum DisplayMode: String, CaseIterable { fullLayout, onlyOffBase, lightShow, lightShowLayers, hud }`; `var title: String` (exactly "Full Layout", "Only Off the Base Layer", "Light Show", "Light Show + Off-Base Layers", "HUD (Layer Name Only)"); `var usesBaseGhost: Bool` (lightShow, lightShowLayers); `var usesDim: Bool` (fullLayout); `var next: DisplayMode` (menu order, wraps); `static let fallback = lightShowLayers`; `static func migrated(from stored: String?) -> DisplayMode` (`panel`→fullLayout, nil/unknown→fallback) | no |
| `Settings.showBaseGhost` / `Settings.dimOnBase` | new (superseded in iteration 2) | `@Published var showBaseGhost: Bool` (default false, key `showBaseGhost`); `@Published var dimOnBase: Bool` (default true, key `dimOnBase`) | no |
| `DisplayPolicy` | new (superseded in iteration 2) | `enum DisplayPolicy { struct Input { mode: DisplayMode; onBase: Bool; anyKeyHeld: Bool; peeking: Bool; editing: Bool; showBaseGhost: Bool; dimOnBase: Bool }; static func capLevel(_ i: Input) -> Double; static func showsBoard(mode: DisplayMode, peeking: Bool) -> Bool; static let fadeDuration = 0.25 }` — levels 1, 0.25, 0.3, 0.12, 0; `showsBoard` is false for HUD unless peeking (HUD + editing shows the pill, not the board); `capLevel` is 0 whenever `showsBoard` is false | no |
| `OverlayOpacity` | new | `enum OverlayOpacity { static func value(setting: Double, hovered: Bool, editing: Bool, peeking: Bool) -> Double; static let hovered = 0.1; static let fadeDuration = 0.15 }` | no |
| `KeyActivity` | new (superseded in iteration 2) | `final class KeyActivity: ObservableObject { @Published private(set) var anyHeld: Bool; func update(pressedCount: Int); func reset() }`; `GhostModel.activity: KeyActivity` | no |
| `GhostModel.isPointerOver` | new | `@Published var isPointerOver: Bool` (false) | no |
| `HoverMonitor` | new | `@MainActor final class HoverMonitor { init(frame: @escaping () -> CGRect, pointer: @escaping () -> CGPoint = { NSEvent.mouseLocation }, install: @escaping (@escaping () -> Void) -> Any? = HoverMonitor.installGlobal, remove: @escaping (Any) -> Void = { NSEvent.removeMonitor($0) }, onChange: @escaping (Bool) -> Void); func start(); func stop(); func handleMove() }` — `install` registers the handler and returns a token (default: `NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved)`); tests inject both closures. `stop()` removes the token and publishes `false` if it was `true`. Known limits: the state is stale until the next move after the overlay appears or editing ends; global monitors do not fire over the app's own windows | no |
| `KeyView.tint(for:)` | new | `static func tint(for resolved: ResolvedKey) -> Int?` returning the tint layer index (nil = uncoloured) | no |
| `DisplayMenu` | new (superseded in iteration 2) | `enum DisplayMenu { struct Item: Equatable { enum Kind: Equatable { case mode(DisplayMode), baseGhost, dim }; let kind: Kind; let title: String; let isOn: Bool; let isEnabled: Bool }; static func items(mode: DisplayMode, showBaseGhost: Bool, dimOnBase: Bool) -> [Item] }` — five mode items in menu order (checked = current), then `Show base layer ghost` (enabled for `usesBaseGhost`) and `Dim on base layer` (enabled for `usesDim`); `AppDelegate` renders it | no |
| stored `displayMode` string | modified | one of the five raw values; `panel` read as `fullLayout` | no |

---

## Task 1: Pure display rules and settings — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

Files: modify `Sources/CornixGhost/Settings.swift`; create `Sources/CornixGhost/DisplayPolicy.swift`, `Sources/CornixGhost/OverlayOpacity.swift`; create `Tests/CornixGhostTests/DisplayPolicyTests.swift`, `OverlayOpacityTests.swift`; modify `SettingsTests.swift`.

- [ ] **Step 1:** Write failing tests: `DisplayMode.migrated` (nil, `panel`, `hud`, junk), `Settings` defaults and persistence of both Bools, the `next` order and wrap, and the per-mode `capLevel` tables of the spec (every mode × onBase × anyKeyHeld × peeking × editing × settings), `OverlayOpacity` precedence with setting 0.5.
- [ ] **Step 2:** Run `swift test --filter "DisplayPolicyTests|OverlayOpacityTests|SettingsTests"`; expect FAIL (types missing).
- [ ] **Step 3:** Implement `DisplayMode`, the two settings (register defaults, load, save back the migrated mode; remove `Key.displayMode` from the registered defaults so a fresh install reads `nil`), `DisplayPolicy` (including `showsBoard`), `OverlayOpacity`. Add title and `showsBoard` tests.
- [ ] **Step 4:** Run the same tests; expect PASS. `swift build` has zero warnings.
- [ ] **Step 5:** Commit `feat(display-modes): display policy and settings`.

---

## Task 2: Any-key-held signal — implements 2

**Covers:** 2.1
**Difficulty:** Easy
**Blocked by:** none

Files: create `Sources/CornixGhost/KeyActivity.swift`, `Tests/CornixGhostTests/KeyActivityTests.swift`; modify `Sources/CornixGhost/GhostModel.swift`, `Tests/CornixGhostTests/GhostModelLiveTests.swift`.

- [ ] **Step 1:** Write failing tests: `KeyActivity` changes only on edges; through `GhostModel.apply(.keys)` one press and release gives two changes, a second key while held gives none, `.cached` resets it.
- [ ] **Step 2:** Run `swift test --filter "KeyActivityTests|GhostModelLiveTests"`; expect FAIL.
- [ ] **Step 3:** Implement `KeyActivity`; in `GhostModel.setPressed` call `activity.update(pressedCount: pressed.count)`; call `activity.reset()` in `resetGlow()`.
- [ ] **Step 4:** Run the tests; expect PASS.
- [ ] **Step 5:** Commit `feat(display-modes): any-key-held signal`.

---

## Task 3: Board rendering — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Hard
**Blocked by:** Task 1, Task 2

Files: modify `Sources/CornixGhost/GhostView.swift`, `EffectsViews.swift`, `KeyView.swift`, `HUDView.swift`; create `Tests/CornixGhostTests/KeyTintTests.swift`. (No `OverlayController.swift` edit: it already re-sizes from `showsHUD` on `displayMode` changes.)

- [ ] **Step 1:** Write failing tests for `KeyView.tint(for:)`: layer key → target layer; own assignment above layer 0 → shown layer; `dimmed` (`KC_TRNS`) → nil; base legend → nil.
- [ ] **Step 2:** Run `swift test --filter KeyTintTests`; expect FAIL.
- [ ] **Step 3:** Extract `KeyView.tint(for:)` and use it in `KeyView.body`.
- [ ] **Step 4:** Remove `GlassPanel` and its `.background` in `GhostView`; delete the type from `EffectsViews.swift` (keep `EditChrome`). Edit chrome stays drawn only while editing.
- [ ] **Step 5:** In `KeyBoardView` split the caps `ForEach` into a cap layer with `.opacity(level)` and `.animation(.easeInOut(duration: DisplayPolicy.fadeDuration), value: level)`; leave the glow `ForEach` above it unchanged. Compute `level` in a small wrapper view observing `model.activity` and `settings`, using `DisplayPolicy.capLevel` with `onBase = model.layerIndex == 0`, `peeking`, `editing`. The board is drawn only when `DisplayPolicy.showsBoard`; HUD in edit mode shows the pill.
- [ ] **Step 6:** Apply `OverlayOpacity.value` (setting `settings.opacity`, `model.isPointerOver`, editing, peeking) to the root of `GhostView` and `HUDView` with `.animation(.easeOut(duration: OverlayOpacity.fadeDuration), value:)`, replacing `effectiveOpacity`.
- [ ] **Step 7:** `swift build` (zero warnings) and `swift test`; expect PASS. Run the built app by hand in each mode once.
- [ ] **Step 8:** Commit `feat(display-modes): cap layer, no panel chrome, overlay opacity`.

---

## Task 4: Pointer hover — implements 4

**Covers:** 4.1, 4.2
**Difficulty:** Normal
**Blocked by:** Task 1, Task 2, Task 3 (added so no two tasks write `GhostModel.swift` or `OverlayController.swift` in parallel)

Files: create `Sources/CornixGhost/HoverMonitor.swift`, `Tests/CornixGhostTests/HoverMonitorTests.swift`; modify `GhostModel.swift`, `OverlayController.swift`.

- [ ] **Step 1:** Write failing tests with injected `frame`/`pointer`/`install`: a move inside calls `onChange(true)` once and a second move inside calls nothing; leaving calls `onChange(false)`; `start()` installs once and `stop()` removes and resets to false; a still pointer (no `handleMove`) produces no calls.
- [ ] **Step 2:** Run `swift test --filter HoverMonitorTests`; expect FAIL.
- [ ] **Step 3:** Implement `HoverMonitor` with `NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved)` as the default `install`; add `GhostModel.isPointerOver`.
- [ ] **Step 4:** In `OverlayController` start the monitor when the panel is on screen and not editing, stop it otherwise (`applyVisible` order out, `applyEditing`), publishing into `model.isPointerOver`; `stop()` resets it to false.
- [ ] **Step 5:** Run the tests; expect PASS; run the app, confirm hover fades and edit mode does not.
- [ ] **Step 6:** Commit `feat(display-modes): hover fade monitor`.

---

## Task 5: Menu, shortcut and persistence — implements 5

**Covers:** 5.1, 5.2, 5.3
**Difficulty:** Normal
**Blocked by:** Task 1, Task 3, Task 4

Files: modify `Sources/CornixGhost/AppDelegate.swift`, `ShortcutActions.swift`, `Hotkey.swift`; create `Sources/CornixGhost/DisplayMenu.swift`, `Tests/CornixGhostTests/DisplayMenuTests.swift`; modify `ShortcutTests.swift`, `SettingsTests.swift`; modify `README.md`, `docs/design.md`.

- [ ] **Step 1:** Write failing tests: `DisplayMenu.items` (five modes in order, current checked, toggles enabled per mode, no other items); `.nextDisplayMode` goes HUD → fullLayout and steps in menu order; `Settings.hudPlacement` and `placement` persist independently (regression guard).
- [ ] **Step 2:** Run `swift test --filter "DisplayMenuTests|ShortcutTests|SettingsTests"`; expect FAIL.
- [ ] **Step 3:** Implement `DisplayMenu`; `AppDelegate.displayMenu()` renders `DisplayMenu.items`; `nextDisplayMode` uses `DisplayMode.next`; update the shortcut detail text ("Cycles the display modes"). `OverlayController` already follows `settings.$displayMode`; no change.
- [ ] **Step 4:** Update README and `docs/design.md` wording for the modes, no panel background and the hover fade.
- [ ] **Step 5:** Run the tests; expect PASS; `swift build` zero warnings.
- [ ] **Step 6:** Commit `feat(display-modes): display menu, shortcut, docs`.

---

## Task 6: Verification by hand — implements 6

**Covers:** 6.1, 6.2
**Difficulty:** Easy
**Blocked by:** Task 3, Task 4, Task 5

Files: none (writes results into `apply.md` at apply time).

- [ ] **Step 1:** `swift build`, `swift test`, `./scripts/build-app.sh`; all clean.
- [ ] **Step 2:** On the Cornix compare with `light-show-layers.png`: base hidden, `MO` held → layer appears tinted with `KC_TRNS` keys uncoloured, typing sparkles, release → fades.
- [ ] **Step 3:** Check each of the five modes, peek, edit mode, hover to 0.1 and back; in Light Show confirm a press draws the full glow with no cap beneath it and the paused badge still shows.
- [ ] **Step 4:** Record `footprint <pid>` and idle CPU per mode, and CPU while moving the pointer over and around the overlay.

---

## Scenario → test (iteration 1; see the end of this file for iteration 2)

display-modes:
- Fresh install default → `SettingsTests.freshInstallDefaultsToLightShowLayers`
- Old panel value migrates → `SettingsTests.storedPanelMigratesToFullLayout`
- Old hud value kept → `SettingsTests.storedHudKept`
- Unknown value → `SettingsTests.unknownModeFallsBackAndIsStored`
- Switch without restart → `DisplayPolicyTests.modeChangeChangesLevel` (the level is a function of the mode) and the hand check in Task 6
- Next display mode wraps → `ShortcutTests.nextDisplayModeWrapsFromHud`
- Full Layout table → `DisplayPolicyTests.fullLayoutTable`
- Only Off the Base Layer table → `DisplayPolicyTests.onlyOffBaseTable`
- Light Show table → `DisplayPolicyTests.lightShowTable`
- Light Show with off-base ghost table → `DisplayPolicyTests.lightShowLayersTable`
- Peek and edit force the board → `DisplayPolicyTests.peekAndEditForceBoard`
- HUD in edit mode → `DisplayPolicyTests.hudEditShowsNoBoard` (`showsBoard` false)
- HUD peek → `DisplayPolicyTests.hudPeekShowsBoard` (`showsBoard` true, level 1)
- Defaults (settings) → `SettingsTests.baseGhostDefault`
- Items enabled per mode → `DisplayMenuTests.enablementPerMode`
- Persisted → `SettingsTests.baseGhostPersists`
- Held layer key → `KeyTintTests.layerKeyTintsToTarget`, `KeyTintTests.ownAssignmentTintsShownLayer`, `KeyTintTests.transparentKeyUncoloured`
- Release → hand check in Task 6
- Cached mode stepping → `DisplayPolicyTests.lightShowLayersTable` (off base → 1, base → 0) and hand check in Task 6
- Fade duration → `DisplayPolicyTests.fadeDurationIs0_25`
- Idle does nothing (layer fade) → hand check, `footprint` and CPU in Task 6
- First press and last release, Second key → removed in iteration 2 (the any-key-held signal was dropped)
- HUD placement persists → `SettingsTests.hudPlacementPersistsAcrossInstances` (guard) and the hand check in Task 6
- Board placement unchanged → `SettingsTests.hudAndBoardPlacementIndependent`
- Empty board → `DisplayPolicyTests.lightShowIdleLevelZero` (cap level 0) and a hand check that nothing draws when idle
- Status still visible → hand check in Task 6 (paused badge in Light Show)
- Tables run headless → `swift test` itself (no window in `DisplayPolicyTests`, `OverlayOpacityTests`)

overlay-app-shell:
- Pointer enters → `HoverMonitorTests.entersPublishesTrue`, `OverlayOpacityTests.hoveredIsOneTenth`
- Pointer leaves → `HoverMonitorTests.leavePublishesFalse`, `OverlayOpacityTests.leaveRestoresSetting`
- Precedence table → `OverlayOpacityTests.precedenceTable`
- Edit mode exempt → `OverlayOpacityTests.editingNeverFaded`
- Peek is faded under the pointer → `OverlayOpacityTests.hoveredWhilePeeking`
- Still pointer → `HoverMonitorTests.stillPointerNoCalls`
- First launch, Click-through, Menu-bar icon, Keyboard connected without cache → existing tests and checks, unchanged
- No background or border → hand check in Task 6 (`GlassPanel` removed, `rg GlassPanel Sources/` is empty)
- HUD mode, Display mode picker → `DisplayMenuTests.modeListAndChecked` (five items, current checked, HUD present) and hand check
- Anchor placement, Dragged frame snaps, Size preset, Hotkey, Shortcuts window, Layer actions → existing tests, unchanged
- No timers or animation when idle, Idle footprint, Live idle footprint, Still pointer is free → hand check in Task 6 with `footprint` and CPU per mode
- No device UI → `DisplayMenuTests.menuHasOnlyAllowedItems`

live-keys:
- Light Show on the base layer → hand check in Task 6: a press draws the full glow with no cap beneath it (the glow layer is not passed the cap level, by construction)
- Idle in Light Show → hand check in Task 6

---

## Iteration 2 (user feedback after the first apply; supersedes the earlier entries where they differ)

Decided with the user while trying the build:
1. Only the hover fade (0.1) and the Opacity setting change opacity: the cap level is only 0 or 1 (no 0.3 / 0.25 / 0.12).
2. `Dim on base layer` is removed (setting, `DisplayMode.usesDim`, menu item). `Show base layer ghost` stays and shows the base at level 1.
3. `KeyActivity` / `anyKeyHeld` are removed; they only served dimming.
4. A lit key (held, fading, or under a ripple pulse) draws its cap and legend whatever the cap level: `KeyGlow.capOpacity(press:pulseFraction:)`, drawn by `KeyGlowView`.

### Contracts (iteration 2 changes)

| Name | new / modified | Shape | public |
|---|---|---|---|
| `DisplayPolicy.Input` | modified | `anyKeyHeld` and `dimOnBase` removed: `{ mode, onBase, peeking, editing, showBaseGhost }` | no |
| `DisplayPolicy.capLevel` | modified | returns 0 or 1 only | no |
| `Settings.dimOnBase`, `DisplayMode.usesDim` | removed | — | no |
| `KeyActivity`, `GhostModel.activity` | removed | — | no |
| `DisplayMenu.Item.Kind` | modified | `.mode(DisplayMode)`, `.baseGhost` (the `.dim` case is removed; 6 items) | no |
| `KeyGlow.capOpacity` / `KeyGlow.pulseFraction` | new | `static func capOpacity(press: Double, pulseFraction: Double) -> Double` = `max(min(1, press / 0.55), pulseFraction)`; `static func pulseFraction(_ p: Pulse, now: TimeInterval) -> Double` = `pulse(p, now) / p.strength` (1 at start, 0 after 1.2 s) | no |
| `KeyGlowView` | modified | takes `resolved: ResolvedKey` and draws the key's `KeyView` under the glow while `capOpacity > 0` (press or pulse) | no |

### Scenario → test (iteration 2)

- Full Layout / Only Off the Base Layer / Light Show / Light Show with off-base layers tables → `DisplayPolicyTests` (levels 0 or 1 only)
- Base layer ghost setting (default, item enabled per mode, persisted) → `SettingsTests`, `DisplayMenuTests`
- Typing on a hidden base layer, Release, Ripple reaches a key → hand check (Task 6) plus `KeyGlowTests.capOpacity…` and `pulseFraction…` for the pure part
- Cap opacity function → `KeyGlowTests.capOpacityFollowsThePressLevel`, `KeyGlowTests.capOpacityTakesTheMaxOfPressAndPulse`, `KeyGlowTests.pulseFractionIsStrengthIndependent`
- Legend with the cap hidden (live-keys) → hand check
- Removed: the Any-key-held signal scenarios (`KeyActivityTests`) and the `Dim on base layer` scenarios.
