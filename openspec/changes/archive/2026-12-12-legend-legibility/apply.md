# Apply Receipt

**Change**: `legend-legibility`
**Iteration**: `1`
**Applied at**: `2026-12-11 23:27`
**Executor**: `subagent-driven-development`

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.legend-legibility`
- **Worktree branch**: `legend-legibility`
- **Feature branch**: `legend-legibility` (the worktree was created by `wt` for this change; no separate feature branch)
- **Base branch**: `main`

---

## Commits

- **Range**: `adce15c..ebff480`
- **Count**: `5` implementation commits (plus the docs tick commit)

---

## Tasks

- **Completed**: `5 of 5` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- none

Post-verify: `origin/main` (#41, #42) was merged at `4dff8d6`. #42 removes the five chord truncations; #41 makes `Home`, `PgUp` and `PgDn` text that truncates at scale 0.6. `fixtureLegibility` now pins `Home`, `PgUp`, `PgDn` (`ebff480`).

Rulings: `LegendFit` shrink uses bisection instead of one proportional step (width is not linear in point size); chord legends (`⇧⌘4`, `⇧⌘5`, `⇧⌥←`, `⇧⌥→`, `⌃⌘␣`) truncate with an ellipsis at scale 0.6, with no short forms, as the spec allows; `lineLimit(for:)` removed as dead code.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| 1 | sequential | `adce15c..5087c03` | APPROVE after 1 fix round | n/a |
| 2 | sequential | `cad1db6..e08ed3b` | APPROVE after 1 fix round | n/a |

Whole-branch review (`adce15c..e08ed3b`): APPROVE; 3 LOW follow-ups (no height test for 2 lines plus caption, `dimmedOpacity` checks the helper, a misleading comment in `fallbackHexFloor`).

---

## Next step

Run `/opsx-verify`.
