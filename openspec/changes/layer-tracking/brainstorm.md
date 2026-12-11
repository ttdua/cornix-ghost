## Design Summary

**Intent.** Firmware does not report the active layer. In live mode the ghost infers it from the layer keys the user presses, the way QMK resolves them, so the shown legends follow the real keyboard. The user's keymap uses only `MO(1)`…`MO(4)` on the thumb keys; the other layer-key kinds are implemented from the issue so the model is complete.

**Behaviour the user sees**
- Live mode: pressing a layer key switches the shown layer at once; releasing it switches back. Keys held keep the legend they were pressed with, even after the layer under them changed.
- **Reset Layer** (menu item and hotkey) clears the tracked state back to base. This is the existing "Base Layer" action, renamed because live mode needs the same escape hatch.
- Cached mode (not live): next/previous/base stepping works as today. In live mode next/previous do nothing; only Reset Layer acts.
- Leaving live (lock, pause, yield, unplug, device switch, suspension) resets the tracker to base, like the highlight reset.
- Rules per layer key: `MO` while held; `TG` toggles on press; `TO` clears to base + n; `DF` changes the default layer; `OSL` until the next non-modifier key releases; `LT(n,kc)` layer on when held past 200 ms or when another key is pressed while it is held, a tap changes nothing; `TT(n)` momentary, toggles after 5 taps.
- Known blind spots (documented in the README): layers changed by macros, combos, tri-layer; taps shorter than one poll.

**Goals.** Instant layer follow over USB, no noticeable delay over BLE; zero idle cost; unit-tested rules including the user's real keymap.
**Non-goals.** Reading the real tapping term from the keyboard; macros, combos, tri-layer.
**Anti-goals.** A timer or polling running while nothing changes; redrawing the whole keyboard on a layer change beyond keys whose legend changed.

**Existing requirements touched** (living specs, `openspec/specs/`)
- `layout-view` "Cached-mode layer stepping": unchanged for cached mode; this change adds live-mode behaviour and renames the base-layer menu item to Reset Layer. It alters the "base-layer" action only by also clearing tracker state.
- `live-keys` "Highlight reset": extended so the tracker resets on the same events.
- `keyboard-session` "No main-thread HID" and `overlay-app-shell` "Idle performance budget": the one-shot `LT` timer below is a bounded exception, present only while an `LT` key awaits its threshold.
- `keycode-legends`: unchanged.

**Idle budget.** Final whole-app performance check (idle under 30 MiB, about 0 % CPU; cached and live; USB and BLE) is recorded in verify.

## Alternatives Considered

### Alternative A: One-shot timer for `LT`/`TT` hold
- **Approach**: While an `LT`/`TT` key is held and its hold threshold has not passed, one 200 ms one-shot timer fires; cancelled on release.
- **Pros**: The layer appears at 200 ms with no other input; matches QMK as seen by the user.
- **Cons**: A timer exists, but only while such a key is held.
- **Why not chosen**: Chosen.

### Alternative B: No timer, lazy evaluation at the next event
- **Approach**: Compare timestamps when the next poll diff arrives.
- **Pros**: No timer at all.
- **Cons**: Holding `LT` still does not change the shown layer until another key moves.
- **Why not chosen**: Misses "held past 200 ms"; acceptable only because the user's keymap has no `LT`, but the issue lists it.

### Alternative C: Poll-driven tick while a timed key is held
- **Approach**: Rely on the existing poll loop to carry a timestamp.
- **Pros**: No new timer.
- **Cons**: Poll loop publishes only diffs; adding heartbeats widens `live-keys` and burns main-thread work.
- **Why not chosen**: More invasive than a scoped one-shot timer.

## Agreed Approach

Alternative A. `LayerTracker` is a pure value-type state machine, fed matrix diffs, the keymap and a time. The model owns it on the main actor; a held `LT`/`TT` key schedules a single one-shot deadline that is cancelled on release.

## Key Decisions

- Pure state machine, no new actor or thread; lives in `GhostModel` on the main actor.
- Held keys keep their press-time legend (stored per position).
- Live mode: next/previous no-ops; Reset Layer acts. Cached mode unchanged.
- One-shot timer only while an `LT`/`TT` hold is pending (user agreed).
- Tracker resets whenever live stops.
- "Base Layer" renamed "Reset Layer" in menu, Shortcuts window and hotkey description.

## Open Questions

None blocking. The `TT` tap window follows QMK defaults (5 taps, 200 ms), assumed.
