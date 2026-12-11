# Apply Receipt

**Change**: `display-modes`
**Iteration**: `2`
**Applied at**: `2026-12-11 18:11`
**Executor**: `subagent-driven-development` (implementer: superspec.implementer; review: superspec.task-reviewer for iteration 1; iteration 2 was user-driven fixes by the implementer, checked by the parent and an independent verifier)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.display-modes`
- **Worktree branch**: `display-modes`
- **Feature branch**: `feat/display-modes`
- **Base branch**: `main`

---

## Commits

- **Range**: `093adb0..fc0d70a`
- **Count**: 22

---

## Tasks

- **Completed**: `15 of 16` checkboxes in tasks.md flipped to `- [x]` (groups 1–5 and 7, and 6.1)
- **Remaining**: 6.2 (hand check on the Cornix, hover/edit/peek behaviour and CPU while moving the pointer or typing). Partly done by hand by the user ("khá ổn rồi"): typing and ripple legends on a hidden base, hover fade and opacity were tried on the real keyboard; the idle footprint and CPU were measured here (see verify.md). Not done: a recorded per-mode walkthrough and pointer-move/typing CPU.

---

## Iteration 2 (user feedback while trying the build)

1. Only the hover fade (0.1) and the Opacity setting change opacity; the cap level is only 0 or 1.
2. `Dim on base layer` and the any-key-held signal were removed.
3. A lit key (held, fading, or under a ripple pulse) draws its own cap and legend whatever the cap level (`KeyGlow.capOpacity`, `KeyGlow.pulseFraction`, `KeyGlowView`).
4. The user will support arm64 only. `build-app.sh` and CI still build a universal app; changing that is outside this change (see Next step).

---

## Contract deviations

- `DisplayPolicy.Input`: also conforms to `Equatable` (tests only). Iteration 2: `anyKeyHeld` and `dimOnBase` removed.
- `KeyBoardView`: gained a `settings: Settings` parameter (internal). Iteration 2: `KeyCapLayer` no longer takes `activity`.
- `DisplayPolicy.showsBoard`: the `editing` parameter was dropped (`showsBoard(mode:peeking:)`); unused. Plan Contracts updated.
- `OverlayController.applyEditing`: ending edit mode no longer orders the panel out while the peek hotkey is held (`!effectiveVisible && !model.isPeeking`).
- Iteration 2, removed: `Settings.dimOnBase`, `DisplayMode.usesDim`, `KeyActivity`, `GhostModel.activity`, `DisplayMenu.Item.Kind.dim` (Display menu now has 6 items).
- Iteration 2, new: `KeyGlow.capOpacity(press:pulseFraction:)`, `KeyGlow.pulseFraction(_:now:)`; `KeyGlowView` takes `resolved: ResolvedKey`.
- Plan Contracts and the spec/design were updated for all of these (plan.md "Iteration 2").

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| 1 | sequential | `093adb0..0536a9a` | spec ✅, quality approved | n/a |
| 2 | sequential | `0536a9a..bd24458` | spec ✅, quality approved (removed in iteration 2) | n/a |
| 3 | sequential | `98a6bd6..cdb4ea5` | spec ❌ (HUD opacity twice) → fixed in `cdb4ea5` | n/a |
| 4 | sequential | `4b49def..6d9d537` | spec ✅, quality approved | n/a |
| 5 | sequential | `a642ee7..c3f7255` | spec ✅; quality fixed (stale docs) | n/a |
| 6 | sequential | `7ff7d83..89e8646` | whole-branch review: Important (Display submenu autoenablesItems) fixed | n/a |
| 7 | sequential | `d914817~..d8ae85e` | no per-task review; independent verifier re-verified the iteration (PASS_WITH_WARNINGS) | n/a |

---

## Next step

Run `/opsx-verify` (iteration 2). Then `/opsx-continue` for finalize. Separate change needed: arm64-only builds (`scripts/build-app.sh`, the `overlay-app-shell` "Build and tests" requirement, CI release).
