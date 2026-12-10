## Design Summary

Cornix Ghost already yields to Entropy at the session level: while `com.ergohaven.entropy` runs, the device is closed, the state is paused and the cached layout stays shown; when Entropy quits, the session reconnects and refreshes. This change completes the yield behaviour with what the issue (#4) still asks for:

- A manual **Pause / Resume** menu item with the same effect as the Entropy gate, for other configurators (Vial desktop, vial.rocks).
- A small on-overlay badge that says why the ghost is paused ("Paused — Entropy is open" or "Paused").
- A seam in `KeyboardSession` so the next change can send a lock command just before the device is released.

What the user sees:

- Start Entropy while the ghost runs: HID traffic stops, the cached layout stays, the menu status and a small badge say "Paused — Entropy is open". Entropy talks to the Cornix undisturbed.
- Quit Entropy: the ghost reconnects and re-reads the layout; edits made in Entropy show within a few seconds.
- Choose **Pause** in the menu: same effect, status and badge say "Paused", and the item becomes **Resume**. Resume reconnects and refreshes.
- If Entropy is running when Resume is chosen, the ghost stays paused for Entropy, and quitting Entropy then reconnects.
- Manual pause is not remembered: the app always starts unpaused.

Existing specified behaviour involved (`openspec/specs/keyboard-session/spec.md`):

- **Entropy gate**: already specifies close-on-launch, paused status, reconnect-and-refresh on quit, and start-paused when Entropy already runs. Kept as is; this change adds the manual pause as a second reason to be paused and does not alter these scenarios.
- **Connection status**: lists four status lines. This change alters it: a fifth line "Paused" for a manual pause.
- **Reload Layout**: "disabled when not connected or paused". Alters nothing; the manual pause counts as paused.
- **Hide When Unplugged**: "paused state MUST NOT count as unplugged". Extends to the manual pause.
- **No main-thread HID**: unchanged; no timer or polling is added.

Out of scope (the issue): unlock, matrix polling, and actually sending a lock command.

## Alternatives Considered

### Alternative A: Separate state for manual pause (chosen)
- **Approach**: A new connection state `pausedManually` next to `pausedForEntropy`; Entropy wins when both apply.
- **Pros**: Status text and badge are exact for each reason; the UI needs no extra flag.
- **Cons**: One more case in every `switch` over the state.
- **Why not chosen**: n/a, this is the agreed approach.

### Alternative B: One paused state plus a reason flag
- **Approach**: Reuse `pausedForEntropy` and carry a "manual" boolean next to it.
- **Pros**: No new enum case.
- **Cons**: The state name lies for a manual pause; every consumer must read two values to pick the right text.
- **Why not chosen**: Wrong status text unless every consumer also checks the flag.

### Alternative C: Persist the manual pause
- **Approach**: Store the pause in `Settings` so it survives restarts.
- **Pros**: A configurator session spanning an app restart stays yielded.
- **Cons**: A forgotten pause leaves the ghost silently dead after a relaunch.
- **Why not chosen**: Surprise on relaunch outweighs the benefit; the pause is a short-lived action.

## Agreed Approach

Alternative A, not persisted. The manual pause is a session input beside the Entropy flag: the session is paused when either is set, the state names the reason (Entropy wins), and leaving the last pause reason reconnects and refreshes the layout. The overlay shows a small text badge while paused, and the lock seam is a hook the session calls with the open device just before releasing it when it enters a pause.

## Key Decisions

1. **Manual pause as its own state**: `pausedManually`, status "Paused", menu item toggles between **Pause** and **Resume**. When both Entropy and manual pause apply, the state is `pausedForEntropy`; Resume while Entropy runs only clears the manual flag.
2. **Not persisted**: the app starts unpaused every run.
3. **Badge**: a small text label shown only while paused, directly under the layer name (in the centre gap when a layout is drawn). Nothing animates and no timer runs.
4. **Lock seam**: an optional `beforeYield` hook on `KeyboardSession`, defaulting to a no-op, called with the open device just before it is closed on entering a pause. It is not called when no device is open. This change sends no HID traffic through it.
5. **Pause menu item stays enabled** in every state, including not connected, because the user may pause before plugging in.

## Open Questions

None blocking. The exact badge geometry and font size are left to design.md and the builder.
