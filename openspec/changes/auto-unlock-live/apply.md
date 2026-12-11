# Apply Receipt

**Change**: `auto-unlock-live`
**Iteration**: `1`
**Applied at**: `2026-12-11 11:26`
**Executor**: `subagent-driven-development` (superspec.implementer per task, superspec.task-reviewer per task and whole-branch)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.auto-unlock-live`
- **Worktree branch**: `auto-unlock-live`
- **Feature branch**: `feat/auto-unlock-live`
- **Base branch**: `main`

---

## Commits

- **Range**: `e8ffa69..ecaec30`
- **Count**: `10`

---

## Tasks

- **Completed**: `6 of 6` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- `EntryResult` / `enterIfUnlocked`: kept `@discardableResult`; `recoverIfUnlocked` returns `Bool` (internal, matches intent of the plan).
- `lockNow` → `quitNow`, `stopAndLock` → `stopForQuit`: a normal quit no longer sends `FE 08` (user decision after the first real-keyboard run); only a quit during the unlock countdown still does. Spec "Lock on exit and yield" / "Lock robustness" updated accordingly (internal API rename, public behaviour change recorded in the delta spec).
- `lockKeyboardOnQuit` option (post-PR, user request): `Settings.lockKeyboardOnQuit`, `KeyboardMenu.Action.toggleLockOnQuit`, `stopForQuit(timeout:lockKeyboard:)`, `quitNow(lockKeyboard:)`; delta spec "Lock on exit and yield", "Lock robustness", "Live menu item and hotkey" updated.
- `UnlockHintOr`: new internal wrapper; `LayerBadge`, `HUDView` and `OverlayController.init` gained an `unlock` parameter (internal, needed to pass `UnlockPromptState` into the views).

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | e8ffa69..0e7e9d8 | approve with notes (fixed in 0e7e9d8) | n/a |
| Task 2 | sequential | 9cb8f97..aaf83d4 | covered by whole-branch review (approve) | n/a |
| Task 3 | sequential | aaf83d4..693af8c | covered by whole-branch review (approve) | n/a |

Later commits on the branch (not separate lanes): `cc2cc16` larger hint, `ecaec30` leave the keyboard unlocked on quit, plus the apply and verify receipts.

Whole-branch review (e8ffa69..693af8c): Approve; its MINOR items (unplug-during-unlock test, stale wording) were fixed in the last commit.

---

## Next step

Run `/opsx-verify`.
