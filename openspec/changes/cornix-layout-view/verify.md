# Verification Report

**Change**: `cornix-layout-view`
**Verified at**: `2026-12-10 16:05`
**Iteration**: `1`
**Verifier**: `parent (pi) with superspec.verifier for independent evidence; fresh commands run in this invocation`

---

## 1. Structural Validation (`openspec validate cornix-layout-view`)

- [x] The command passes for this change

**Result**:

```text
Change 'cornix-layout-view' is valid   (exit 0)
⚠ [WARNING] keycode-legends/spec.md: ADDED "QMK v6 keycode legends": Requirement text is very long (>500 characters)
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked

`openspec instructions apply` progress: 21 of 21 complete, 0 remaining.

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | n/a | no |

---

## 3. Requirement Evidence

- [x] ADDED / MODIFIED: implementation evidence (file / line)
- [x] REMOVED: not applicable (no REMOVED requirements)
- [x] RENAMED: not applicable

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| VialLayout model | ADDED | Pass | `VialLayout.swift:17,32,87` (struct, `decode`, size check) |
| KLE geometry | ADDED | Pass | `KLEGeometry.swift:16,24,54,55,64-66` (isLeft, keys, encoder and option skip) |
| Layout cache | ADDED | Pass | `LayoutCache.swift:9,17,27-34,38,47` (atomic save, last-used, load) |
| Debug fixture import | ADDED | Pass | `FixtureImport.swift:3,22-28` (`#if DEBUG`), `main.swift:19-32`; release binary lacks `import-fixture` (strings count 0) |
| QMK v6 keycode legends | ADDED | Pass | `KeycodeLegends.swift`, `KeycodeTables.swift` |
| Fixture legends | ADDED | Pass | `KeycodeLegendsTests.fixtureLayer0Legends`, `fixtureLayer3CustomKey` |
| Layout drawing | ADDED | Pass | `GhostView.swift:25,41-45,75-87`, `KeyView.swift:35,67-72,88` |
| Transparent key fall-through | ADDED | Pass | `LayerResolver.swift:14-24` |
| Layer colors and names | ADDED | Pass | `LayerPalette.swift:4,18`, `GhostModel.swift:67`, `Settings.swift:33,46-48,134` |
| Cached-mode layer stepping | ADDED | Pass | `GhostModel.swift:70-75`, `AppDelegate.swift:82-84,128-131,260-262`, `Hotkey.swift:80,121-123` |
| Empty ghost with layer badge | MODIFIED | Pass | `GhostView.swift:75-87` (keys with a layout, badge placeholder without) |
| Overlay controls | MODIFIED | Pass | `Hotkey.swift:80`, `AppDelegate.swift:128-131`; `ShortcutsWindow` lists `allCases` |
| Idle performance budget | MODIFIED | Pass | `rg 'Timer\|TimelineView' Sources/` finds 0; footprint 18 MB, CPU 0.0 % measured during apply (not re-run) |

---

## 4. Scenario Coverage

- [x] Every scenario maps to a test or a recorded manual check
- [x] The project test command was run fresh in this step

**Test command**: `swift test` (cwd: the worktree)
**Result**: exit 0, 72 tests passed, 0 failed; `swift build` 0 warnings

46 scenarios: 13 vial-layout-data, 10 keycode-legends, 11 layout-view, 12 overlay-app-shell. Automated tests cover the data, legend, resolver, stepping, cache, import, shortcut and metrics scenarios (see `plan.md` "Scenario → test", whose names were re-synced to the real test names in this run). Manual checks, done during apply on the real screen and not re-run here: fixture drawn on screen with layer stepping 0 to 9 to 0, idle footprint, release build ignoring the flag, click-through, menu-bar icon, Layer Names window, menu items. The inherited overlay scenarios keep their existing tests (`PlacementTests`, `ShortcutTests`).

| Scenario group | Test |
|---|---|
| Fixture decodes, bad buffer | `VialLayoutTests` |
| Fixture key set, rotation, option skip, label at index 4, halves | `KLEGeometryTests` |
| Round trip, last used, corrupt or missing, import seeds and fails | `LayoutCacheTests` |
| Legends (basic, layer, custom, multi-line, transparent, out of range, tap-hold, unknown, fixture) | `KeycodeLegendsTests` |
| Fall-through, tint | `LayerResolverTests` |
| Stepping, wrap, reset, no layout, names | `GhostModelTests` |
| Layer actions, hotkey IDs, defaults | `ShortcutTests` |
| Placeholder and fixture bounds | `GhostMetricsTests` |

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

**Drift warnings** (non-blocking):

- `HUDView.swift:49` `.animation(.easeOut(duration: 0.15), value: model.layerName)` runs once per layer-name change, so stepping layers triggers it. It is unchanged from the base commit `1d88bc4` and never runs while idle, but the main spec says no running animation; decide whether to keep or remove it.
- Plan contracts compared with the code and matched: `VialLayout`, `CustomKeycode`, `KLEKey`/`KLEGeometry`, `Legend`/`KeycodeLegends`, `LayoutCache`, `ResolvedKey`/`LayerResolver`, `LayerPalette`, `GhostModel`, `HotkeyAction`, `FixtureImport`, `GhostMetrics`, `KeyView`, `--import-fixture`. The deviations in apply.md (bounds-based `GhostMetrics`, extra `GhostModel` members, `KeyView.origin`, debug-only `FixtureImport`) match the code.
- Not verified: the on-disk file format `layouts/<uid>.json` / `last-used` was compared only through tests (`LayoutCacheTests`), not against a stored sample.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean (`git status --porcelain`: empty before this receipt)

**Commit range**: `a6b25a2..3891d93` (15 commits, 32 files)

---

## Overall Decision

- [x] PASS_WITH_WARNINGS: proceed, noting the warnings below

### Issues

- **WARNING** `HUDView.swift:49`: pre-existing 150 ms name animation also fires on layer steps. Recommendation: remove the `.animation` and `.transition` on the HUD name if the strict "no animation" reading is wanted, otherwise accept it.
- **WARNING** `specs/keycode-legends/spec.md`: the first requirement is over 500 characters (validate warning). Recommendation: split it into basic/layer/custom requirements at archive time.
- **SUGGESTION** The layer menu items stay enabled with no cached layout. Recommendation: disable them when `model.layout == nil`.
- **SUGGESTION** Hyper+L may clash with Microsoft Office. Recommendation: none unless a clash is reported (the Shortcuts window flags failed registrations).
- **SUGGESTION** The Layer Names window was checked only through pure-function tests. Recommendation: open it once by hand.

**Next step**:

Run `/opsx-continue` with the worktree as working directory to create the finalize artifact, then `/opsx-archive`.
