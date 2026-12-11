# Verify Receipt

**Change**: `display-modes`
**Iteration**: `1` (copied from apply.md)
**Verified at**: `2026-12-11 17:23`
**Worktree**: `/Users/naicoi/Projects/oss/cornix-ghost.display-modes` (branch `display-modes`)
**Commit range**: `093adb0..6f1ce7d` (15 commits including this receipt's predecessor commits)

## Overall Decision

**PASS_WITH_WARNINGS**: no CRITICAL issue, fresh tests green, but check 3/4 evidence for hardware, visual and measurement scenarios is not verified (Task 6.2 not run).

## Fresh run

- `swift build` (cwd: worktree): exit 0, 0 `warning:` lines (incremental build; a clean compile was not repeated).
- `swift test` (cwd: worktree): exit 0, **499 tests passed**.
- `openspec validate display-modes`: exit 0, 1 of 1 passed. `--strict` exits 1 only on 3 "requirement text is long (>500 chars)" warnings (Display modes, Key board visibility rules, Hover fade).
- `rg GlassPanel Sources`: no hits.
- `rg -n "Timer|TimelineView|DispatchSourceTimer" Sources`: 13 hits, all pre-existing; none added by `git diff 093adb0..HEAD`.

## Checks

1. **Structural validation**: PASS (non-strict). Strict warnings listed above.
2. **Task completion**: 13 of 14 ticked. Open: 6.2 (hand check on the Cornix and footprint/CPU measurements), reason: needs the keyboard and a running app; left for the user. Recorded, not counted as complete.
3. **Requirement evidence**: PASS for every ADDED/MODIFIED requirement. Evidence: DisplayMode/migration `Settings.swift:5-41,183-187`; cap levels `DisplayPolicy.swift:25-42`; cap layer + 0.25 s fade `KeyView.swift:164-190`; glow outside cap level `KeyView.swift:146-160`; any-key-held `KeyActivity.swift`, `GhostModel.swift:56,108,192`; opacity `OverlayOpacity.swift`, `GhostView.swift:50-70`, `HUDView.swift:52-60`; hover `HoverMonitor.swift`, `OverlayController.swift:167,337-357`; menu `DisplayMenu.swift`, `AppDelegate.swift:158-180`; shortcut `ShortcutActions.swift:72`; no panel background (`GlassPanel` removed). The MODIFIED "Keyboard-dependent features deferred" and "Overlay controls" are reflected in the menu (7 items).
4. **Scenario coverage**: every test named in plan.md exists and asserts its scenario (verifier confirmed per file). Fresh test run recorded above. Scenarios with **no automated test** (hand-check only, not verified): display-modes "Release", "Idle does nothing", "Empty board", "Status still visible", live-keys "Light Show on the base layer" and "Idle in Light Show", overlay-app-shell "No background or border", "HUD mode"/"Display mode picker" rendering, "No timers or animation when idle", "Idle footprint", "Live idle footprint", "Still pointer is free", and the real pointer-enter/leave opacity wiring.
5. **Design and contract coherence**: matched. Contract entries (DisplayMode, Settings.showBaseGhost/dimOnBase, DisplayPolicy, OverlayOpacity, KeyActivity, GhostModel.isPointerOver, HoverMonitor, KeyView.tint, DisplayMenu, stored displayMode) compared with the code; deviations in apply.md (`showsBoard` without `editing`, `KeyBoardView.settings`, `Input: Equatable`, `applyEditing` peek guard) match the code. Design names `capsLevel`/`isHeld` were stale and are fixed in 6f1ce7d. design.md says the panel is never ordered out for an empty board: true; it is still ordered out when the ghost is hidden or unplugged, which is a separate case.
6. **Clean tree**: clean at `5890921`; the range is recorded above.

## Issues

### CRITICAL
None.

### WARNING
- **Task 6.2 not run** (visual match, five modes, hover/edit/peek, footprint under 30 MiB, ~0 % CPU idle, CPU while moving the pointer). Recommendation: run it on the Cornix before finalize and record numbers in finalize.md.
- **Display submenu enablement** (`autoenablesItems = false`, fixed in 89e8646) is only unit-tested as pure data; check by hand that the two toggles grey out outside their modes.

### SUGGESTION
- `HoverMonitorTests.stillPointerNoCalls` only checks that `start()` makes no call; add a case that sends `handleMove` with an unchanged pointer twice.
- `HoverMonitor` could call `handleMove()` once on `start()`, so a pointer resting over the overlay fades without a move (spec "Still pointer" allows the current behaviour).
- Three requirement texts exceed 500 characters; split if `--strict` is ever required.
- The clean-compile zero-warning claim was not re-verified (incremental build).

## Next step

`/opsx-continue` (worktree as working directory) to create the finalize artifact, then `/opsx-archive`. Do 6.2 first.
