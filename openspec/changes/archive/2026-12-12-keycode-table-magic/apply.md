# Apply Receipt

**Change**: `keycode-table-magic`
**Iteration**: `1`
**Applied at**: `2026-12-12 13:38`
**Executor**: `subagent-driven-development` (superspec.implementer, superspec.task-reviewer; sequential lanes)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.keycode-table-magic`
- **Worktree branch**: `keycode-table-magic`
- **Feature branch**: `change/issue-31`
- **Base branch**: `main`

---

## Commits

- **Range**: `bbec47d..b182276` (after the scaffold commit bbec47d)
- **Count**: `8`

---

## Tasks

- **Completed**: `8 of 8` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- `KeycodeLegends.Range.special`: new internal constant gating the table lookup to `0x7000-0x7FFF`; the plan did not name it (internal, no shape change to LegendTable).
- Magic legend text (spec and golden updated, user decision): `Swap` caption became `⇄`, face `CapC` became `Cap`, `NKRO` became `NKR`, right Alt-GUI face `⌥⌘` with captions `R⇄`/`R↶`, because the real render truncated them at scale 0.6.
- Fixture count: 62 codes (not 64) still fall back after this change, because `Boot` and `EEPR` already resolved; pending list is literal (7 backlight, 20 RGB, 13 RGB matrix, 22 specials).

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `bbec47d..bccd9c2` | pass with minor (finding fixed) | n/a |
| Task 2 | sequential | `bccd9c2..8eeeca8` | pass with notes (fixed) | n/a |
| Task 3 | sequential | `8eeeca8..7091cf3` | user-reviewed 0.6 render, text shortened | n/a |
| Whole branch | sequential | `bbec47d..7091cf3` | approve with notes (minor 1 fixed in b182276) | n/a |

---

## Next step

Run /opsx-verify
