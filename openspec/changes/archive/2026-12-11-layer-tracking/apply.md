# Apply Receipt

**Change**: `layer-tracking`
**Iteration**: `1`
**Applied at**: `2026-12-11 10:03`
**Executor**: `subagent-driven-development` (superspec.implementer, superspec.task-reviewer; tasks run sequentially, no parallel lanes)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.layer-tracking`
- **Worktree branch**: `layer-tracking`
- **Feature branch**: `feat/layer-tracking`
- **Base branch**: `main`

---

## Commits

- **Range**: `79391e1..0fc12ac` (the receipt commit follows)
- **Count**: `19`

---

## Tasks

- **Completed**: `16 of 16` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: none

Caveat for verify: 5.1 and 5.2 were done by hand on one Bluetooth LE connection. Cached idle 17 MB / 0.0 % CPU; live idle 26 MB, about 2 % total CPU (off-main poll thread; main thread 0.0 %). USB was not measured separately, and no per-transport split exists for cached mode. The user confirmed all four thumb `MO` keys switch layers correctly, and that a held key keeps its legend.

---

## Contract deviations

- `LayerAction.isModifier`: false for wrapped codes such as `LGUI(C)` (true only for plain `0xE0…0xE7` and `OSM`); `decode(OSM)` is nil. Matches the spec; the original contract text said "mod wrappers".
- `LayerStack`: gained `onLayers` and `resolve(_:in:)`; `layerCount` defaults to `Int.max` until the first `apply`; resolve falls back to layer 0 when every on-layer is KC_TRNS (QMK).
- `LayerTapTiming`: gained `pending`, `settle`, `pressTT`, `releaseTT`, `reset`.
- `GhostModel`: now `@MainActor` (it owns the hold timer), which added `@MainActor` to `ShortcutActions`, `AppDelegate`, `OverlayController`, `SuspensionObserver` and `MainActor.assumeIsolated` in `main.swift`; `init(settings:now:sleep:)` with defaults.
- `LayerLegends`: new helper resolving each key at its press layer; `GhostModel.isHoldTimerPending` is a test-only accessor.
- `MenuTitles`: new enum holding `resetLayer`, instead of a loose constant.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| 1 | sequential | 79391e1..d389e36 | clean after 1 fix round | n/a |
| 2 | sequential | 007d3e1..a8cd74d | clean after 1 fix round | n/a |
| 3 | sequential | 32bf459..5a1249f | approved, 0 fix rounds | n/a |
| 4 | sequential | 08311fd..0814c05 | approved, 0 fix rounds | n/a |
| 5 | sequential | manual measurements | n/a | n/a |

Final whole-branch review: Spec ✅, Quality approved; one Important (record transport limitation in verify), minors resolved or parked (double refreshResolved on layout change, optional holdTimer).

---

## Next step

Run `/opsx-verify`.
