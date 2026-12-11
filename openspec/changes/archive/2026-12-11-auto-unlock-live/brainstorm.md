## Design Summary

Open the app and use it at once. When a keyboard connects locked (and is not paused for Entropy), the session
starts the Vial unlock flow itself; the user only holds the unlock keys. There is no dialog or window for it:
while the keyboard waits for the hold, the ghost's centre gap between the two halves (where the layer badge
sits) shows "Hold A + S" and the countdown, in the ghost's own style, and returns to the layer name when the
flow ends. The existing unlock prompt panel is removed, so Cancel and its focus handling go with it.

Research (recorded in `docs/design.md`): Entropy cannot read key state on a locked keyboard either; it prompts
for the same unlock. One hold per power cycle is the floor.

- Declined or failed unlock → cached mode, quietly; the existing "Live keys: off — Unlock…" retries.
- Yield to Entropy locks the keyboard (unchanged). Quit does **not** lock it (decision after the first real-keyboard
  run: the user wants the next launch live with no hold); sleep and screen lock do not either. Trade-off: while
  unlocked, other programs can write the keymap and read the matrix. A menu toggle **Lock Keyboard on Quit** (default off, added on user request after the PR was opened) lets users who prefer the lock get it back.

Changes to specified requirements (also "Lock on exit and yield" and "Lock robustness": quit no longer sends `FE 08`): `live-keys` "Opt-in live mode" (the session starts `FE 06` itself at
connect), "Unlock prompt" (replaced by the in-ghost hint, no Cancel button, no panel), "Unlock flow" (user cancel
goes away; the flow ends by success, decline or failure). `keyboard-session` unchanged. Deviations from issue
#14: no "Unlock automatically" setting, no separate prompt.

## Alternatives Considered

### Alternative A: Hint in the ghost's centre gap
- **Approach**: the badge area shows the unlock keys and countdown while unlocking.
- **Pros**: no extra window, no focus stealing, matches the keyboard look, reuses the badge slot.
- **Cons**: needs the ghost visible; a hidden ghost shows nothing while the flow runs.
- **Why not chosen**: chosen.

### Alternative B: Keep the floating prompt panel
- **Why not chosen**: user wants no extra dialog.

### Alternative C: Read keys while locked (Input Monitoring)
- **Cons**: cannot see `MO` holds; needs a permission; rejected in design.md.
- **Why not chosen**: out of scope.

## Agreed Approach

Alternative A.

## Key Decisions

- One automatic attempt per connection; no auto retry after decline or failure.
- Never auto-start while paused (Entropy or manual).
- The flow starts even if the ghost is hidden; hiding already suspends polling only after live.
- HUD mode shows the same hint in its pill. Placeholder (no layout) canvas shows it in place of the badge.
- No new timer or polling; the hint redraws only when the countdown changes.

## Open Questions

None.
