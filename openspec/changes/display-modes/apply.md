# Apply Receipt

**Change**: `display-modes`
**Iteration**: `1`
**Applied at**: `2026-12-11 17:08`
**Executor**: `subagent-driven-development` (implementer: superspec.implementer; review: superspec.task-reviewer, one seat per task plus a whole-branch review)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.display-modes`
- **Worktree branch**: `display-modes`
- **Feature branch**: `feat/display-modes`
- **Base branch**: `main`

---

## Commits

- **Range**: `093adb0..5890921`
- **Count**: 14

---

## Tasks

- **Completed**: `13 of 14` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: 6.2 (hand check on the Cornix against `light-show-layers.png`, each of the five modes, hover, edit and peek, and the footprint, idle CPU and pointer-move CPU per mode). It needs the keyboard and a running app, so it is left for the user; `/opsx-verify` must report it as not run.

---

## Contract deviations

- `DisplayPolicy.Input`: also conforms to `Equatable` (tests only).
- `KeyBoardView`: gained a `settings: Settings` parameter so the cap layer can read the mode and the two settings (internal).
- `DisplayPolicy.showsBoard`: the `editing` parameter was dropped (`showsBoard(mode:peeking:)`); it was unused, because HUD draws no board while editing either way. Plan Contracts updated.
- `OverlayController.applyEditing`: ending edit mode no longer orders the panel out while the peek hotkey is held (`!effectiveVisible && !model.isPeeking`); behaviour fix needed so the hover monitor and peek stay consistent.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| 1 | sequential | `093adb0..0536a9a` | spec ✅, quality approved | n/a |
| 2 | sequential | `0536a9a..bd24458` | spec ✅, quality approved | n/a |
| 3 | sequential | `98a6bd6..cdb4ea5` | spec ❌ (HUD opacity applied twice) → fixed in `cdb4ea5` | n/a |
| 4 | sequential | `4b49def..6d9d537` | spec ✅, quality approved | n/a |
| 5 | sequential | `a642ee7..c3f7255` | spec ✅; quality fixed (stale docs in `docs/design.md`) | n/a |
| 6 | sequential | `7ff7d83..89e8646` | whole-branch review: Important I1 (Display submenu `autoenablesItems`) fixed in `89e8646`, M1 fixed | n/a |

Whole-branch review: no Critical; one Important (fixed). Not re-reviewed after the fix: the fix is one line plus a dead parameter removal; `swift build` has zero warnings and `swift test` passes 499 tests.

---

## Next step

Run `/opsx-verify`. Task 6.2 (hardware and measurement checks) is still open.
