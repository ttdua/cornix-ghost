# Verification Report

**Change**: `app-skeleton`
**Verified at**: `2026-12-10 15:20`
**Iteration**: `1`
**Verifier**: parent agent (inline, no delegated verifier); all evidence collected in this run in `/Users/naicoi/Projects/oss/cornix-ghost.app-skeleton`

---

## 1. Structural Validation (`openspec validate <change>`)

- [x] The command passes for this change

```text
$ openspec validate app-skeleton --strict
Change 'app-skeleton' is valid   (exit 0)
```

---

## 2. Task Completion (`tasks.md`)

- [x] Every box is ticked

`grep -c '^- \[x\]'` = 16, `grep -c '^- \[ \]'` = 0. `openspec instructions apply` reports 16/16.

| Open task | Reason | Blocks archive? |
|---|---|---|
| none | | |

---

## 3. Requirement Evidence

| Requirement | Operation | Status | Evidence (file:line) or reason |
|---|---|---|---|
| App identity | ADDED | Pass | `AppDelegate.swift:6-9` (name, bundleID, supportDirectoryName); `Settings.swift:21` suite; `Resources/Info.plist:7-16`; built app `plutil -p` shows `dev.ttdua.cornix-ghost`, `CornixGhost`, "Cornix Ghost". The support directory is only a constant (no file is written yet); see WARNING 1 |
| Menu-bar app without Dock icon | ADDED | Pass | `AppDelegate.swift:33` `.accessory`; `Info.plist:27` `LSUIElement`; run: System Events `background only` = true, menu-bar window present |
| Empty ghost with layer badge | ADDED | Pass | `GhostModel.swift:6` "Layer 0"; `GhostView.swift:81`; `OverlayController.swift:19` `ignoresMouseEvents = true`, `:17` `.statusBar` level; run: 496x190 on-screen window; screenshot showed the glass panel with "Layer 0" and no keys |
| Overlay controls | ADDED | Pass (partly exercised) | anchors/placement `Placement.swift:108`, screen choice `OverlayController.swift:287,337`, sizes `AppDelegate.swift:145-149`, `DisplayMode` panel/hud `Settings.swift:4`, hotkeys `Hotkey.swift:121`, shortcuts window `ShortcutsWindow.swift:157`. Run: Hyper+D toggled HUD and back (`defaults` showed `hud`, then `panel`); see section 4 for what was not exercised |
| No ZSA-specific code | ADDED | Pass | `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` gives only `main.swift:3`; `Package.swift` has no `linkerSettings`; `rg 'Timer|TimelineView|DispatchWorkItem|IOHID|URLSession|sqlite' Sources/` empty |
| Build and tests | ADDED | Pass | clean `swift build`: 0 warnings; `swift test`: 12 passed; `build-app.sh` made a universal (x86_64 arm64) app whose ad-hoc signature verifies |
| Licensing and credit | ADDED | Pass | `LICENSE:3-4` Tomas Bulva then ttdua; `README.md:20` credits Voyager Ghost, `:28-30` build and run |
| Keyboard-dependent features deferred | ADDED | Pass | `AppDelegate.swift` menu has no connection, unlock, reload, unplug, dim, hold or LED items (read in full); `rg 'Dim on Base'` empty |
| Idle performance budget | ADDED | Pass | run: footprint 12 MB, CPU 0.0 % (`top -l 3`) after 12 s idle; no Timer/TimelineView; see SUGGESTION 1 |

---

## 4. Scenario Coverage

- [x] The project test command was run fresh in this step

**Test command**: `swift test` (in the worktree)
**Result**: exit 0, 12 tests passed (7 PlacementTests, 5 ShortcutTests), 0 failed. `swift build`: 0 warnings.

| Scenario | Test / evidence |
|---|---|
| Bundle metadata | build-app.sh + `plutil -p` (this run) |
| Support directory | Not verified: constant exists, nothing uses it, no test (WARNING 1) |
| Launch | run: `background only` true, status item window |
| First launch | run: 496x190 window; screenshot read |
| Click-through | `OverlayController.swift:19`; not tested by clicking (read) |
| Menu-bar icon | `Icon.swift` has no `systemName`; the only `Image(systemName:)` is the clear button at `ShortcutsWindow.swift:87`, not an icon |
| Anchor placement | `PlacementTests` (`theMenuShowsOnlyItsOwnPositions`, `anchorsFromRowsAndColumns`); menu click not exercised |
| Dragged frame snaps to nearest anchor | `PlacementTests.aDraggedFrameComesBackWhereItWas`, `closeToTheMiddleSnapsToTheCentre` |
| Size preset | run: Hyper+] changed 496x190 to 540x207 and Hyper+[ back (apply run); menu click not exercised |
| HUD mode | run: Hyper+D set `displayMode` to `hud` and back to `panel`; HUD window size 238x68 (apply run) |
| Hotkey | `ShortcutTests`; run: Hyper+D and Control-Option-Command-G worked (apply run) |
| Shortcuts window | `ShortcutTests.shortcutsAreSavedAndReadBack`; title at `ShortcutsWindow.swift:157`; window not opened |
| Source grep | rg run this step |
| No network or HID | rg run this step |
| Clean build | `swift build` after `rm -rf .build`: 0 warnings |
| Tests | `swift test` run this step |
| License file | `head LICENSE` |
| README | `README.md:20,28-30` |
| No device UI | menu code read; no such items |
| No timers or animation when idle | rg run this step; top shows 0.0 % CPU |
| Idle footprint | `footprint` 12 MB, `top` 0.0 % CPU |

Not verified (no automated test and no mouse run): menu clicks for anchor, size, screen choice; edit-mode drag; opening the Shortcuts window; a real click through the panel. The code behind them is unchanged upstream code. This caps the outcome at PASS_WITH_WARNINGS.

---

## 5. Design and Contract Coherence (warning only)

- [x] Decisions in design.md match the code
- [x] Contracts in plan.md, with the Contract deviations recorded in apply.md, match the code

Contracts compared:
- SwiftPM target and test target: `Package.swift` matches.
- `AppInfo`: `AppDelegate.swift:5-9` matches the updated entry.
- `GhostModel`: `GhostModel.swift:3-10` matches the updated entry (`@Published layerName`, `isEditing`, `isPeeking`).
- `scripts/build-app.sh`: output path, ad-hoc `codesign`; per-arch build and `lipo` is a recorded deviation.
- `Info.plist` and UserDefaults suite: match.

**Drift warnings** (non-blocking):

- `design.md` says `--render-icon` stays "only if the icon is redrawn"; it stays and works (consistent).
- `docs/design.md` (Testing section) names XCTest, but the project now uses Swift Testing (recorded deviation in `apply.md`; `CLAUDE.md` says so). Update `docs/design.md` at some point.
- The plan's Scenario → test table lists `ShortcutTests` for the hotkey scenario, but those tests cover titles, IDs and storage, not hotkey firing; the hotkey firing was checked by running the app.

---

## 6. Clean Tree and Commit Range

- [x] Working tree is clean

`git status --short` printed nothing (`build/` and `.build/` are ignored).

**Commit range**: `7bc4b37..29777af` (HEAD, includes the apply receipt; code range in `apply.md` is `7bc4b37..f06f388`), 15 commits.

---

## Issues

### CRITICAL
None.

### WARNING
1. **Support directory is a constant only** (`AppDelegate.swift:9`). The spec says the app "SHALL store its files" there and `supportDirectoryName` has no user. Recommendation: keep it (identity is fixed by the issue) and let the first change that writes a file (the layout cache) use it; add a test then. Not blocking.
2. **Menu, edit-mode drag, screen choice, Shortcuts window and a real click-through were not exercised** in this run. Recommendation: do one manual pass of these on the built app during the final E2E (this app skeleton is the first of several changes).

### SUGGESTION
1. `HUDView.swift:49` has `.animation(.easeOut(duration: 0.15), value: model.layerName)`. It runs only when the name changes (never now), so it is not an idle animation, but a strict reading of "no running animation" could drop it.
2. Update `docs/design.md` Testing section to say Swift Testing (Command Line Tools have no XCTest).
3. Add a test for `AppInfo` constants (bundle ID, support directory name) if a later change wants the identity scenarios covered by `swift test`.

---

## Overall Decision

- [ ] PASS
- [x] PASS_WITH_WARNINGS: no CRITICAL issues, fresh tests green (12/12, 0 build warnings); a few scenarios are checked by reading or by the earlier manual run only (see section 4 and WARNING 1-2)
- [ ] FAIL

**Next step**:

Run `/opsx-continue` with `/Users/naicoi/Projects/oss/cornix-ghost.app-skeleton` as the working directory to create the finalize artifact, then `/opsx-archive`.
