# Apply Receipt

**Change**: `icon-first-legends`
**Iteration**: `1`
**Applied at**: `2026-12-12 18:10`
**Executor**: `subagent-driven-development` (implementer: `superspec.implementer`; reviewer: `superspec.task-reviewer`)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.icon-first-legends`
- **Worktree branch**: `icon-first-legends`
- **Feature branch**: `icon-caption-legends`
- **Base branch**: `main`

---

## Commits

- **Range**: `3906096..539e009`
- **Count**: `10`

---

## Tasks

- **Completed**: `11 of 11` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- `KeyIcon.cursorArrow`: internal computed property `(style, pointsLeft)?` added so `KeyView` and tests share one mapping for the six code-drawn icons instead of a six-way branch. Not a public contract.
- `ArrowCursorGlyph` geometry: arrow tip moved from x 0.36 to 0.40 (head arms 0.52 to 0.56) after task review, so the wide Block mark clears the arrowhead. Shape signature unchanged.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `3906096..db466c1` | approved with 1 nit (fixed) | n/a |
| Task 2 | sequential | `db466c1..2e8f021` | changes requested, fixed in `ed74bcb`; two notes left: duplicate SF symbols are spec-named, render size checked in Task 4 | n/a |
| Task 3 | sequential | `2e8f021..0e8d40a` | approved with notes (edge-case tests added in `0ed3a4d`) | n/a |
| Task 4 | sequential | `0e8d40a..539e009` | parent checked renders and suite (610 pass, 0 warnings) | n/a |
| Whole branch | n/a | `3906096..539e009` | approved | n/a |

Rulings: 0. Tasks ran one after another in one worktree: Tasks 1 and 2 both edit `KeyIcon` and `KeyIconSymbol`.

---

## Next step

Run `/opsx-verify`. Before archive, run `/opsx-sync`: the living `keycode-legends` spec still describes the old `Home` text and `M0`.
