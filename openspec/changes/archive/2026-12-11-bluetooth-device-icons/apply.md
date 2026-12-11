# Apply Receipt

**Change**: `bluetooth-device-icons`
**Iteration**: `2`
**Applied at**: `2026-12-11 19:40`
**Executor**: `subagent-driven-development` (superspec.implementer + superspec.task-reviewer, sequential in one worktree)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.bluetooth-device-icons`
- **Worktree branch**: `bluetooth-device-icons`
- **Feature branch**: `bluetooth-device-icons` (the pre-created session worktree branch; no separate `spec/` branch existed, so no extra worktree was cut)
- **Base branch**: `main`

---

## Commits

- **Range**: `0da0406..HEAD` (HEAD is the commit that adds this receipt; iteration 2 adds the profile-colour commit)
- **Count**: see `git log --oneline 0da0406..HEAD`

---

## Tasks

- **Completed**: `12 of 12` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- Iteration 2 (user decision after seeing renders): the profile dot is replaced by the profile colour as the cap tint, no number. `Legend.badge`/`ResolvedKey.badge`/`ProfileDot` unchanged; `KeyView.tint(for:)` added (internal). Design, plan, tasks and spec updated.
- Iteration 1: none. Design and plan values were aligned to the shipped sizes (glyph 0.34 × unit with an 11 pt floor, dot 0.55 of the glyph, dot offset into the cap corner); these are tuning values, not contracts.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `2797ab6..33e7cdb` | pass with notes (test fixed) | n/a |
| Task 2 | sequential | `3808b4b..00f374b` | approve with notes (resolved) | n/a |
| Task 4 (iter. 2) | sequential | see git log | tests 459 pass, renders checked at 0.6/1.0 by parent | n/a |
| Task 3 | sequential | n/a (spec check, no code) | covered by whole-branch review | n/a |

---

## Verification evidence

- `swift build`: 0 warnings; `swift test`: 459 passed (iteration 2). Footprint and CPU measured in iteration 1; iteration 2 only changes a colour choice and removes the dot overlay.
- Screenshots (`CORNIX_DUMP_KEYS=1 swift test --filter KeyRenderTests`) viewed for BT0–2, SWITCH, mouse key at scales 0.6 and 1.0.
- Idle footprint 26–27 MiB (`footprint <pid>`); idle CPU the same as the `0da0406` baseline (3–5 % steady, start-up spike on both); no timers or animation added.
- Whole-branch review: pass with notes, no blocking findings.

---

## Next step

Run `/opsx-verify`. The earlier whole-branch review covered iteration 1; iteration 2 is a small, tested change (one function, one test).
