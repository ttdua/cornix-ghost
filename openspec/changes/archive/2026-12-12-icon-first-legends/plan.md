# Icon-first legends Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Show chords, navigation keys and macros as icon-first legends (issue #43) and widen the caption fit margin to 0.98.

**Architecture:** New `KeyIcon` cases (SF Symbol or code-drawn). `KeycodeLegends.modified(_:)` consults an exact-code table for six system chords, then a rule for `KC_LEFT`/`KC_RIGHT` chords (modifier set, right-hand bit ignored), then the existing face-plus-caption path. `KeyView` draws the Bar/Block arrows through a `Shape`, like `BluetoothGlyph`.

**Tech Stack:** Swift 5 mode, SwiftUI, AppKit, Swift Testing, SwiftPM. No new dependency.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `KeyIcon` | modified | adds `home, spotlight, emoji, desktop, missionControl, crop, shot, lineLeft, lineRight, macro, barLeft, barRight, blockNarrowLeft, blockNarrowRight, blockWideLeft, blockWideRight`; each has a `label` | no |
| `KeyIconSymbol.name(for:)` | modified | returns `house`, `magnifyingglass`, `face.smiling`, `desktopcomputer`, `rectangle.3.group`, `viewfinder`, `camera.viewfinder`, `arrow.left.to.line`, `arrow.right.to.line`, `wand.and.stars` for the SF cases; nil for the six code-drawn cases | no |
| `ArrowCursorGlyph` | new | `struct ArrowCursorGlyph: Shape { enum Style { case bar, blockNarrow, blockWide }; let style: Style; let pointsLeft: Bool }`, in `Icon.swift` | no |
| `KeycodeLegends.modified(_:)` | modified | order: system-chord table, then arrow rule, then shifted symbol / face plus caption | no |
| `LegendFit.widthMargin` | modified | `CGFloat` 0.96 to 0.98 | no |

---

## Task 1: Fit margin and text keys — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Easy
**Blocked by:** none

Files: `Sources/CornixGhost/LegendFit.swift`, `Sources/CornixGhost/KeycodeTables.swift`, `Sources/CornixGhost/KeycodeLegends.swift` (`KeyIcon.home`), `Sources/CornixGhost/KeyIconSymbol.swift`, `Tests/CornixGhostTests/LegendFitTests.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`

- [ ] **Step 1:** Write failing tests: `LegendFit` accepts a width of `0.98 * w` and rejects above; `Word` fitted at unit 20 is not truncated; `0x004A` is `.icon(.home)`, `0x004B` is `Pg\nUp`, `0x004E` is `Pg\nDn`; the two lines each have size at least 6.
- [ ] **Step 2:** Run `swift test --filter "LegendFitTests|KeycodeLegendsTests"`; expect FAIL.
- [ ] **Step 3:** Change `widthMargin` to 0.98; map `Home` to the new `home` icon (`house`) in `KeycodeTables.systemIcons`; set `PgUp`, `PgDn` to the two-line text in `navigation`; add `home` to `KeyIcon` and its label and symbol.
- [ ] **Step 4:** Run the same tests; expect PASS. Commit `feat(keycode-legends): house icon and two-line paging keys (#43)`.

---

## Task 2: Icons and code-drawn arrows — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Normal
**Blocked by:** none

Files: `Sources/CornixGhost/KeycodeLegends.swift` (`KeyIcon`), `Sources/CornixGhost/KeyIconSymbol.swift`, `Sources/CornixGhost/Icon.swift`, `Sources/CornixGhost/KeyView.swift`, `Tests/CornixGhostTests/KeyIconSymbolTests.swift` (new)

Task 1 also edits `KeyIcon` and `KeyIconSymbol`; run after Task 1 or rebase, one writer per file.

- [ ] **Step 1:** Write failing tests: every new SF case returns a symbol name for which `NSImage(systemSymbolName:)` is non-nil; the six code-drawn cases return nil; every new case has a non-empty `label`.
- [ ] **Step 2:** Run `swift test --filter KeyIconSymbolTests`; expect FAIL.
- [ ] **Step 3:** Add the cases, labels and symbol names to `KeyIcon` and `KeyIconSymbol`.
- [ ] **Step 4:** Add `ArrowCursorGlyph` in `Icon.swift`: an arrow polyline plus a vertical bar (bar), a narrow filled rect (blockNarrow) or a wide filled rect (blockWide) at its head; mirrored when `pointsLeft` is false. In `KeyView.face`, branch for the six code-drawn icons like `bluetoothFace` (white, same size as a key icon, no animation).
- [ ] **Step 5:** Run the tests and `swift build`; expect PASS, zero warnings. Commit `feat(keycode-legends): icons and code-drawn cursor arrows (#43)`.

---

## Task 3: Chord and macro resolution — implements 3

**Covers:** 3.1, 3.2, 3.3
**Difficulty:** Normal
**Blocked by:** Task 1, Task 2

Files: `Sources/CornixGhost/KeycodeLegends.swift`, `Sources/CornixGhost/KeycodeTables.swift`, `Tests/CornixGhostTests/KeycodeLegendsTests.swift`

- [ ] **Step 1:** Write failing tests from the scenarios: system chords (`0x082C`, `0x092C`, `0x0152`, `0x0A21`, `0x0A22`, `KC_F11`), the arrow rule for left and right modifiers (including `0x1450`-style right-hand codes), a non-arrow chord `LGUI(KC_A)` unchanged, `LCTL(LSFT(KC_A))` unchanged, macro `0x7700` and `0x7705`.
- [ ] **Step 2:** Run `swift test --filter KeycodeLegendsTests`; expect FAIL.
- [ ] **Step 3:** Add `KC_F11` (`0x44`) to the icon keys as `.desktop`. In `KeycodeLegends` add the six-row exact-code table and `arrowChord(mods:key:)` (mods masked with `~0x10`: `0x08` line, `0x04` bar, `0x02` narrow, `0x06` wide; only for keys `0x4F`, `0x50`); call both at the top of `modified(_:)`. Make `Range.macro` return `Legend(face: .icon(.macro), caption: "\(n)")`.
- [ ] **Step 4:** Run the tests; expect PASS. Commit `feat(keycode-legends): icon-first chord and macro legends (#43)`.

---

## Task 4: Golden lists, fit checks and render — implements 4

**Covers:** 4.1, 4.2, 4.3
**Difficulty:** Normal
**Blocked by:** Task 3

Files: `Tests/CornixGhostTests/KeycodeGoldenTests.swift`, `Tests/CornixGhostTests/ComposedLegendFitTests.swift`, `Tests/CornixGhostTests/KeyRenderTests.swift`, `Tests/CornixGhostTests/LegendTableTests.swift`, `openspec/changes/icon-first-legends/`

- [ ] **Step 1:** Update the golden entries for `0x004A`, `0x004B`, `0x004E`, `0x0044`, the 13 chord codes, and `0x7700`; run `swift test --filter KeycodeGoldenTests`.
- [ ] **Step 2:** Update `LegendTableTests` (`0x7700` is the macro icon with caption `0`); update `KeyRenderTests` truncation expectation (`Home`, `PgUp`, `PgDn` no longer truncated at 0.6; remaining truncated set measured and recorded); extend `ComposedLegendFitTests` for the new captions and the two-line faces; assert icon-first legends have no hex fallback.
- [ ] **Step 3:** Render the layers (`CORNIX_DUMP_KEYS=1 swift test --filter dumpComposedLayers`), look at the PNGs: Bar, Block and line arrows, `Word`, `Char`, `Line` and `Pg`/`Up` are whole and readable at 0.6 and 1.0.
- [ ] **Step 4:** Run `swift build` (zero warnings) and `swift test`; expect all PASS. Commit `test(keycode-legends): golden and fit checks for icon-first legends (#43)`.

---

## Scenario → test

- Basic and modified keys → `KeycodeLegendsTests` (`LGUI(KC_A)` composed)
- Shifted symbols → `KeycodeLegendsTests` (unchanged shifted symbols)
- Shift with another modifier or without a shifted form → `KeycodeLegendsTests` (Task 3 chord tests)
- Composed legend for modifier-wrapped keys → `KeycodeLegendsTests`, `KeycodeGoldenTests`
- Fixture chords have an icon-first legend → `KeycodeGoldenTests`
- Navigation chord rule ignores the right-hand bit → `KeycodeLegendsTests` (Task 3)
- F11 and the system chord table → `KeycodeLegendsTests` (Task 3)
- Bar and Block arrows are code-drawn → `KeyIconSymbolTests` (Task 2)
- Home and paging keys → `KeycodeLegendsTests` (Task 1)
- Navigation and delete keys are text → `KeycodeLegendsTests` (`Del`, `End`)
- Right-hand modifier marker in a composed legend → `KeycodeLegendsTests` (unchanged)
- Composed legends fit the cap → `ComposedLegendFitTests`
- Wrapped power and mouse keys, Modified key with an unknown base key, Layer-key, custom and other scenarios → existing tests, unchanged
- Macro and custom ranges not shadowed → `LegendTableTests`
- Entropy keycode coverage, Special legends fit the cap, Gate widened without shadowing → existing `EntropyKeycodeCoverageTests`, `LegendTableFitTests`, `LegendTableTests`
- Width margin → `LegendFitTests` (Task 1)
- Icon-first fixture legibility → `KeyRenderTests` (Task 4)
- Code-drawn arrow icons → `KeyIconSymbolTests` and the rendered PNG check (Task 4)
- Legend legibility scenarios (floor, fits unchanged, short form, truncation, fallback hex, fixture legibility) → existing `LegendFitTests`, `KeyRenderTests`
