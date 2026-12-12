# Apply Receipt

**Change**: `keycode-table-specials`
**Iteration**: `1`
**Applied at**: `2026-12-12 17:25`
**Executor**: `subagent-driven-development` (implementer `superspec.implementer`, reviewer `superspec.task-reviewer`, sequential)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.keycode-table-specials`
- **Worktree branch**: `keycode-table-specials`
- **Feature branch**: `keycode-table-specials` (same branch: the worktree was created by `wt` on this name, so no nested worktree and no merge step at finalize)
- **Base branch**: `main`

---

## Commits

- **Range**: `01c25b8..HEAD` (after the rebase onto `main` at `01c25b8`; before it the range was `89f489f..HEAD` on the old base `2f6bc55`)
- **Count**: `10` (9 before this receipt)

---

## Tasks

- **Completed**: `10 of 10` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

---

## Contract deviations

- Worktree = feature branch: a nested worktree on the same branch name is impossible; finalize pushes and opens the PR directly (user decision).
- `EntropyKeycodeCoverageTests.pendingCodes`: the `0x7C02…0x7C7B` group was removed in Task 2 instead of Task 4 step 1, to keep the commit green.
- `LegendTableFitTests`: the 4-character count is skipped for `LM` captions in Task 3 instead of Task 4 step 2.
- `LegendTable` caption of `0x7C73`: `CapW` became `Cap` (the 0.6 render truncated `CapW`); spec, plan, brainstorm and tests updated.
- `LegendTable` TD caption rule: `TD`+n up to 99 became `TDn` below 10 and the bare number from 10 up (`TD99` truncated at 0.6); spec, plan, tasks, brainstorm and tests updated.
- `LM` fit: captions of three or more modifier glyphs truncate at scale 0.6 and `R⇧⌃⌥⌘` also at 1.0 in the real render path; accepted like the existing multi-modifier legends. The plan fallback (drop the `R` marker) does not help and was not applied. Spec scenario and requirement text, design risk and tests updated.
- `Make` (`0x7C14`): flagged by `LegendFit` at 0.6, whole in the rendered image; accepted as borderline, pinned by `makeCaptionBorderline`; spec and design updated.
- Rebase on `main` after #48 (lighting legends) merged: conflicts in `LegendTable.swift`, `EntropyKeycodeCoverageTests.swift` and `LegendTableFitTests.swift` were resolved by keeping both sides (`rows = special + magic + lighting + tool + dynamic`, shared `dumpRow` helper of #48). `pendingCodes` is now empty, so no Entropy fixture code falls back; the delta spec says so. Commit shas in this receipt before the rebase are pre-rebase shas.
- Deferred minors of Task 3 (pairwise row overlap, boundary tests, `ResolvedKey.caption` doc, shared LM range constant) were done in Task 4.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `89f489f..ca80908` | APPROVE | n/a |
| Task 2 | sequential | `96e7f22..6cdd382` | APPROVE | n/a |
| Task 3 | sequential | `131356f..3f19bbe` | APPROVE | n/a |
| Task 4 | sequential | `edcdea1..a270bf8` | CHANGES, fixed in `a270bf8`, artifacts reconciled in `a3419c0` | n/a |

Whole-branch review (`89f489f..a3419c0`): APPROVE; its Medium finding (`Make` in spec and design) was fixed in the artifacts.

---

## Next step

Run `/opsx-verify`.
