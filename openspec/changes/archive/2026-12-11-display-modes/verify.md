# Verify Receipt

**Change**: `display-modes`
**Iteration**: `2` (copied from apply.md)
**Verified at**: `2026-12-11 18:11`
**Worktree**: `/Users/naicoi/Projects/oss/cornix-ghost.display-modes` (branch `display-modes`)
**Commit range**: `093adb0..c249a08` (23 commits, before this receipt)

## Overall Decision

**PASS_WITH_WARNINGS**: no CRITICAL issue, fresh tests green, the structural and evidence checks pass. Task 6.2 (recorded per-mode hand check, pointer-move and typing CPU) is not complete, so it is recorded as not verified.

## Fresh run (this invocation)

- `swift build --scratch-path /tmp/dm-clean-build` (clean compile, cwd: worktree): exit 0, **0 warnings** (independent verifier); my own `touch` + `swift build`: 0 warnings.
- `swift test` (cwd: worktree): exit 0, **494 tests passed**.
- `openspec validate display-modes`: exit 0, valid. 4 warnings: requirement text over 500 characters (Display modes, Key board visibility rules, Lit key shows its legend, Hover fade).
- `rg dimOnBase|KeyActivity|anyKeyHeld|usesDim|GlassPanel Sources Tests`: no hits.
- Timers: `git diff 093adb0..HEAD -- Sources` adds no `Timer`, `TimelineView` or `DispatchSourceTimer`.

## Checks

1. **Structural validation**: PASS (4 length warnings).
2. **Task completion**: 15 of 16 ticked. Open: **6.2**, reason: needs the keyboard and a person. Partly done by the user on the real Cornix (typing and ripple legends on a hidden base, hover fade, opacity: "khá ổn rồi"); the recorded per-mode walkthrough and the pointer-move/typing CPU are not done. Not counted as complete.
3. **Requirement evidence**: PASS. Cap level 0/1 `DisplayPolicy.swift:21-42`; lit-key legend `KeyGlow.swift:39-44`, `KeyGlowView.swift:51-55`; Display menu 5+1 and `autoenablesItems = false` `AppDelegate.swift:158`, `DisplayMenu.swift:16`; hover `HoverMonitor.swift`, `OverlayController.swift`; opacity `OverlayOpacity.swift`, `GhostView.swift`, `HUDView.swift`; migration `Settings.swift`.
4. **Scenario coverage**: PARTIAL. 57 scenarios in the three delta specs. Plan Scenario → test names were corrected to existing tests in c249a08's parent commit (`DisplayPolicyTests`, `SettingsTests.baseGhostDefault`, `KeyGlowTests.capOpacity…`/`pulseFraction…`). Hand-check only, not verified by tests: lit-key legend on screen, Release, Idle does nothing, Empty board, Status still visible, Cached mode stepping, footprint and CPU scenarios under the pointer and while typing.
5. **Design and contract coherence**: PASS with a note. Code, spec and design.md agree. plan.md keeps iteration 1 text (Contracts rows, Tasks 1–3); these are marked superseded and the "Iteration 2" section lists the removed and new contracts. apply.md "Contract deviations" matches the code.
6. **Clean tree**: clean; range recorded above.

## Performance (budget: idle under 30 MiB, ~0 % CPU)

Measured here on arm64, release build, Cornix attached, nothing pressed, Entropy not running:

| | CPU, mean over 90 s | phys_footprint |
|---|---|---|
| `main` | 3.3 % | 22 MB |
| `display-modes` | 4.4 % | 22 MB |

Footprint is within budget. The CPU is the off-main HID polling thread (`PollLoop`, `VialTransport`), present on `main` too; the spec reports it instead of budgeting it to zero. The difference (about 1 point) is within the noise of a single run (runs of the same binary ranged 4 to 35 % while other builds ran). Earlier higher numbers came from the universal build running as x86_64 under Rosetta and from start-up. **Not measured:** CPU while the pointer moves over the overlay (HoverMonitor) and while typing/ripples run.

## Issues

### CRITICAL
None.

### WARNING
- **6.2 not complete**: record a per-mode walkthrough and measure the CPU while moving the pointer and while typing, then tick 6.2.
- **Build is still universal** (`scripts/build-app.sh`, `overlay-app-shell` "Build and tests", CI release) although the user supports arm64 only. Out of scope here; needs its own change.
- The four long requirement texts can be split if `openspec validate --strict` is ever required.

### SUGGESTION
- `HoverMonitor.start()` could call `handleMove()` once, so a pointer already resting on the overlay fades without moving.
- `HoverMonitorTests.stillPointerNoCalls` only proves `start()` makes no call; add two equal `handleMove` calls.
- Tick the `- [ ]` step boxes in plan.md, or leave them: tasks.md is the official status.

## Next step

`/opsx-continue` (worktree as working directory) to create finalize, then `/opsx-archive`. Finish 6.2 first if you want it ticked.
