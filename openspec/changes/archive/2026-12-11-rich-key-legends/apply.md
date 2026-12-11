# Apply Receipt

**Change**: `rich-key-legends`
**Iteration**: `1`
**Applied at**: `2026-12-11 11:09`
**Executor**: `subagent-driven-development`

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.rich-key-legends`
- **Worktree branch**: `rich-key-legends`
- **Feature branch**: `feat/rich-key-legends`
- **Base branch**: `main`

---

## Commits

- **Range**: `4157da6..58c57b6` (feature-branch HEAD 4157da6; implementation commits 0f3be95, ba2eb02, 58c57b6; range ends at the receipt commit)
- **Count**: `3`

---

## Tasks

- **Completed**: `18 of 18` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

Per-key check (4.2): `CORNIX_DUMP_LEGENDS=1 swift test --filter dumpLegendTable` dumped all 4 layers (all 56 positions each) of the real keymap; every key matches the QMK v6 meaning, no hex fallback. 137 distinct keycodes are covered by the golden list. Build zero warnings, 389 tests pass. Footprint 19 MB (main 18 MB); idle CPU same as main (~4.5-5 % by `ps`, not caused by this change; no timers added). Not done: visual check of icon/caption rendering on a running keyboard and SF Symbols on macOS 14 (host macOS only).

---

## Contract deviations

- `ResolvedKey.text`: added a computed `text` (icon faces read as ""), used by tests and UnlockPrompt; internal, not in plan Contracts.
- Review rulings: `0xA2` relabelled "ClrAgn"; `0x65` is "App" and `0x76` "Menu" (QMK v6); the `R` caption is not kept through LT/mod-tap wrappers (rare, outside the spec scenarios); icon `accessibilityLabel` not added (out of scope).

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| 1 | sequential | 4157da6..0f3be95 | approve with notes | n/a |
| 3 | sequential | 0f3be95..ba2eb02 | covered by whole-branch review | n/a |
| 2 | sequential | ba2eb02..58c57b6 | covered by whole-branch review | n/a |
| 4 | sequential | no code | whole-branch approve | n/a |

---

## Next step

Run /opsx-verify
