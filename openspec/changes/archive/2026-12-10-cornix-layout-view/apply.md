# Apply Receipt

**Change**: `cornix-layout-view`
**Iteration**: `1`
**Applied at**: `2026-12-10 15:50`
**Executor**: `subagent-driven-development` (implementer and task-reviewer agents, one task at a time; tasks 2 and 3 implemented with sequential lanes in one worktree; the parent ticked tasks.md)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.cornix-layout-view`
- **Worktree branch**: `cornix-layout-view`
- **Feature branch**: `feat/cornix-layout-view`
- **Base branch**: `main`

---

## Commits

- **Range**: `a6b25a2..HEAD` (HEAD is the commit that adds this receipt; the last code commit is `a7c4a10`)
- **Count**: `17` before this receipt

---

## Tasks

- **Completed**: `21 of 21` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

Real-screen check of 7.1: debug import, then launch. The ghost showed 50 keys with rotated thumb keys, the layer-switch keys tinted, and Hyper+L stepped layer 0 to 9 and back to 0. Idle footprint 18 MB, CPU 0.0 %. `swift build` has 0 warnings, `swift test` passes 72 tests, no `Timer`/`TimelineView` in `Sources/`, release binary has no `import-fixture` string and starts normally with `--import-fixture /nonexistent`.

---

## Contract deviations

All internal (no `public` contracts); each is recorded in `plan.md` Contracts.

- `GhostMetrics`: init is `init(scale:bounds:)` taking `KeyBounds?` from `GhostModel.keyBounds`, not `layout: [KLEKey]?`, so bounds are computed once per layout.
- `GhostModel`: added `keyBounds`, `resolvedKeys`, `centreGap`; `layerIndex` is `private(set)`; `layerName` is computed and no longer `@Published` (it refreshes through `settings.$layerNames`).
- `KeyView`: extra `origin` parameter; the basic-key table lives in a new `KeycodeTables.swift`.
- `FixtureImport`: wrapped in `#if DEBUG`; named error cases; `LayoutCache.save` rejects non-hex UIDs with `invalidUID`.
- Spec text: the mod-tap scenario in `keycode-legends` now says mod-tap shows the tap key only (ruling: short legends; the plan already said so).
- Ruling on KLE: a lone `rx` resets the cursor to `(rx, ry)` with the stored `ry`, giving `7,4` at y = 3.75. The thumb clusters render mirror-symmetric on the real screen, which supports this.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `a6b25a2..46b1862` | Approve | n/a |
| Task 2 | sequential | `824a9b9..f3a23f1` | Approve with notes, addressed in `f3a23f1` | n/a |
| Task 3 | sequential | `46b1862..f220dca` | Request changes (small), fixed in `f220dca` | n/a |
| Task 4 | sequential | `f0412c2..739d7c9` | Approve | n/a |
| Task 5 | sequential | `739d7c9..8db81e0` | Approve with minor notes, addressed in `daa538c` | n/a |
| Task 6 | sequential | `8db81e0..ceec947` | Approve with changes, fixed in `daa538c` | n/a |
| Task 7 | sequential | `daa538c..a7c4a10` | Whole-branch review: Approve with notes, README and KLE log fixed in `a7c4a10` | n/a |

Open minor notes, not fixed: the HUD name animation (`HUDView.swift`) predates this change; Hyper+L may clash with Microsoft Office on Mac (visible in the Shortcuts window if so); the layer menu items stay enabled with no cached layout (stepping is a no-op).

---

## Next step

Run `/opsx-verify`.
