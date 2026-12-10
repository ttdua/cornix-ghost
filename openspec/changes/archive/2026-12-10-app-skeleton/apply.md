# Apply Receipt

**Change**: `app-skeleton`
**Iteration**: `1`
**Applied at**: `2026-12-10 14:50`
**Executor**: `subagent-driven-development` (implementer: superspec.implementer; reviewer: superspec.task-reviewer; Task 6 and Task 7 done by the parent)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.app-skeleton`
- **Worktree branch**: `app-skeleton`
- **Feature branch**: `feat/app-skeleton`
- **Base branch**: `main`

---

## Commits

- **Range**: `7bc4b37..f06f388` (the receipt commit follows `f06f388`)
- **Count**: `13`

---

## Tasks

- **Completed**: `16 of 16` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- `AppInfo`: gained `name`, `bundleID`, `supportDirectoryName` (absent upstream); internal, plan updated.
- `GhostModel`: `layerName` is `@Published var` (not static); adds `isPeeking`; visibility stays in `Settings.ghostVisible`; no longer an Oryx HID delegate and has no `start()`; internal, plan updated.
- `GhostMetrics`: now a fixed 14x5 placeholder canvas; internal.
- `DisplayMode`: reduced to `panel` and `hud`; stored old raw values fall back to `panel`; internal.
- `scripts/build-app.sh`: universal binary built per architecture (`--triple`) and joined with `lipo`, because `--arch a --arch b` needs xcbuild from full Xcode, which is not installed; same output.
- Tests: ported from XCTest to Swift Testing because XCTest is unavailable with only the Command Line Tools; 12 tests (the old-preset migration test was removed with the dead migration code).
- Removed as dead upstream code (fresh bundle, no migration per design.md): `windowOrigin`, `hudOrigin`, `HotkeyPreset`, `carryOverOldPositions`.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `7bc4b37..0b835d9` | pass | n/a |
| Task 2 | sequential | `3b5d399..a9f68bf` | pass (1 Important carried to Task 3, fixed) | n/a |
| Task 3 | sequential | `d292904..5a73099` | pass with warnings (2 Minor fixed) | n/a |
| Task 5 | sequential | `d7faaf7..0e295a5` | pass with warnings (Minor fixed) | n/a |
| Task 4 | sequential | `0e295a5..7999b40` | pass (Minor clipping fixed, re-rendered) | n/a |
| Task 6 | sequential | `7999b40..afdd22b` | parent-written docs; covered by the whole-branch review | n/a |
| Task 7 | sequential | `afdd22b..2ed6cb4` | parent-run checks (below); covered by the whole-branch review | n/a |
| Final fix wave | sequential | `2ed6cb4..f06f388` | approve | n/a |

Whole-branch review (`7bc4b37..2ed6cb4`): pass with fixes; Important items 1 and 2 fixed in `f06f388` and re-reviewed (approve). Tasks 4 and 5 ran after 3 because both build in the same worktree.

## Acceptance evidence (run by the parent on `f06f388`)

- `swift build`: zero warnings; `swift test`: 12 passed.
- `./scripts/build-app.sh`: `build/Cornix Ghost.app`, `x86_64 arm64`, ad-hoc signature verifies; Info.plist has `dev.ttdua.cornix-ghost`, `CornixGhost`, "Cornix Ghost", `LSUIElement` 1.
- `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/`: only `main.swift:3` credit comment.
- No `Timer`, `TimelineView`, `DispatchWorkItem`, `IOHID`, `URLSession`, sqlite in `Sources/`.
- Running app: no Dock icon (background-only), menu-bar item and a 496x190 on-screen ghost showing "Layer 0" (screenshot checked); Hyper+D toggles HUD (238x68) and back; Hyper+] / [ resize 540x207 / 496x190; Control-Option-Command-G hides and shows; quit via AppleScript works.
- Idle: `footprint` 13 MB, CPU 0.0 %.
- Not exercised: the menu items by mouse (macOS Accessibility not granted to scripts), multi-screen choice, a real drag in edit mode; they use unchanged upstream code.

---

## Next step

Run `/opsx-verify`.
