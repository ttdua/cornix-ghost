# Apply Receipt

**Change**: `key-cap-visuals`
**Iteration**: `1`
**Applied at**: `2026-12-11 05:36` (updated after dropping the layer pill)
**Executor**: `subagent-driven-development` (implementer: superspec.implementer; reviewer: superspec.task-reviewer; sequential lanes)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.key-cap-visuals`
- **Worktree branch**: `key-cap-visuals`
- **Feature branch**: `feat/key-cap-visuals`
- **Base branch**: `main`

---

## Commits

- **Range**: `b3faa50..HEAD` (see the last commit of this branch; b3faa50 = scaffold commit on the feature branch)
- **Count**: `see git log`

---

## Tasks

- **Completed**: `13 of 13` (5.2 confirmed by hand by the user after finalize; the former `12 of 13` was at apply time)
- **Previously**: `12 of 13` checkboxes in tasks.md flipped to `- [x]` (1.1-1.3, 2.1-2.3, 3.1-3.3, 4.1 (dropped by the user), 4.2, 5.1)
- **Remaining**: `none`

Evidence recorded for 5.1 / partial 5.2 (no keyboard attached to the session):
- `swift build`: 0 warnings; `swift test`: 432 passed (HEAD 919c2e4).
- Idle, app built by `scripts/build-app.sh`, no press: `phys_footprint` 22 MB; CPU about 4 % in `top` after 20 s. The unchanged `main` build (ef70f60) measured the same on this machine (about 4.4 % CPU, 20 MB), so the CPU is baseline, not from this change; investigate separately.
- Not done: visual comparison with `light-show-layers.png` and `layer-hold.png`, and the burst-typing footprint check.

---

## Contract deviations

- `KeyGlow.isActive`: plan had `isActive(state:now:)`; Task 1 used plain values, later removed. `KeyGlow.endTime(pressed:pressedAt:releasedAt:pulses:)` is the only activity rule (also added: `KeyGlowSchedule`, `GlowStyle`, `KeyBounds.centre(of:)`, `KeyGlow.isInReach`).
- `GhostModel` glow clock: `glowSeconds(Date)` dropped after review (wall clock vs `ContinuousClock`); only `glowNow` remains.
- `KeyPressState`: fields are `private(set)` and mutated through methods that notify once before mutating; `pressed` no longer `@Published`.
- Glow drawing: second layer in `KeyBoardView` above all caps (not an overlay inside each `KeyView`), so neighbours do not cover the bloom. `KeyView` carries no press state or colour inputs.
- Pulses are cleared when Ripples turns off (settings subscription), not at the next press.
- Pulse colour ignores the held-layer-key target colour; only a held layer key glows in its target colour.
- Menu: `KeyEffectMenu` helper added instead of editing `LiveMenuTests`.
- Scope change by the user's decision: the "LAYER n" layer pill is not built (removed `LayerPill`); the layer name in the centre gap over the keys is also no longer drawn (`LayerBadge` compact draws nothing outside edit mode); spec scenarios "Layer pill label" and "Pill without a cache" and the pill sentence were removed and "Custom name" reworded in `specs/layout-view/spec.md`, and a scenario "No layer name over the keys" added. The issue's scope item "Layer pill" is therefore not met on purpose.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | `b3faa50..0e521d5` | approve with notes (resolved) | n/a |
| Task 2 | sequential | `80bdd5b..62c7479` | approve with notes (resolved in 62c7479) | n/a |
| Task 3 | sequential | `6259a44..0336026` | approve with notes (resolved in 0336026) | n/a |
| Task 4 | sequential | `8535bf9..58b429e` | pass | n/a |
| Task 5 | sequential | by hand | open (5.2) | n/a |
| Whole branch | n/a | `b3faa50..58b429e`, fixes `919c2e4` | approve with notes (F1-F4, F6 resolved; F5, F7 acknowledged) | n/a |

---

## Next step

Run /opsx-verify. Task 5.2 stays open until the by-hand comparison on the Cornix is recorded.
