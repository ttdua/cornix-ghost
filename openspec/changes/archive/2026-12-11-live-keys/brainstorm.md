## Design Summary

**Intent.** Cached mode (locked keyboard, layer chosen by hotkey) is the default and stays quiet. Live mode is an opt-in extra: the user picks **Unlock…**, holds the unlock keys, and from then on the keys they hold light up on the ghost, over USB and Bluetooth. If the keyboard is already unlocked when the app connects, live starts silently. The app never starts an unlock by itself and never prompts.

**What the user sees**

- Menu, locked: `Live keys: off — Unlock…` (also a hotkey action). Menu, live: `Live keys: on` with no action needed. Menu, no keyboard / paused: the item is disabled.
- Unlock prompt: a small panel with the unlock keys' legends from the cached layer-0 keymap ("Hold A + S") and the countdown. It tolerates the countdown bouncing over BLE (2→1→2), and has a Cancel button that closes it. It closes by itself on success or when the keyboard stops reporting progress.
- Live: held keys get a bright highlight; press and release redraw only that key. The shown layer stays the cached-mode layer (layer following is the next change).
- Locked mid-session (the keyboard re-locks itself, power cycle): silently back to cached mode, menu shows Unlock… again, no prompt.
- Sleep, screen lock, ghost hidden: polling stops; the keyboard stays unlocked, and live resumes without user action. Quit and yielding to Entropy lock the keyboard (`FE 08`); sleep and hide do not.

**Goals.** Opt-in unlock, live key lights on USB and BLE, no nag, never leave the keyboard unlocked after quit or an Entropy yield, main thread idle with nothing moving.

**Non-goals / out of scope.** Following layers from layer keys (`LayerTracker`, next change). Writing the keymap. Retrying unlock automatically. Persisting "live on" across launches (live is re-entered only by the keyboard still being unlocked).

**Anti-goals.** A prompt appearing without a user action; a poll or timer running while nothing changes; a key press redrawing the whole keyboard; touching the keyboard while Entropy runs.

**Living specs involved** (cited so nothing is re-decided silently)

- `keyboard-session` "No main-thread HID": states "no timer or polling runs while nothing changes" and "main thread receives only connection-state changes and replaced layouts". This change **extends** it: the main thread also receives live-mode changes and held-key diffs. Idle with no keys moving still means no timer on the main thread; the poll loop itself is HID work off the main thread.
- `keyboard-session` "Yield hook": "This change MUST send no HID traffic through it." That sentence was scoped to the change that introduced the hook. This change **alters** it: the hook now carries the lock on yield.
- `keyboard-session` "Entropy gate" / "Manual pause": the yield path (`SessionCore.yield()`) is where lock-before-close goes; manual pause counts as a yield (design: "when yielding to Entropy"; the keyboard must not stay unlocked while the app steps aside), so lock on both.
- `vial-protocol` "Vial command encoding" and "No writes to the keymap": new commands `FE 05/06/07/08` and `02 03` are added to the encoder; none of them writes the keymap. The `VialClient` doc comment "sends only read commands" is no longer true; unlock/lock change keyboard state, not the keymap.
- `layout-view` "Cached-mode layer stepping" and the layer badge: unchanged.
- `overlay-app-shell` "Idle performance budget": must still hold in live with no keys moving.

## Alternatives Considered

### Alternative A: Poll loop inside `SessionCore`
- **Approach**: the session actor owns the poll task, unlock state and the prompt state; it delivers `SessionUpdate` cases for live state and pressed keys.
- **Pros**: one owner of the device, so the Entropy/pause/close rules already apply to it; the lock-on-yield ordering is a single code path.
- **Cons**: `SessionCore` is already ~280 lines and mixes connection, reading and delivery; adding unlock flow, pacing and diffing makes it a god actor.
- **Why not chosen**: violates the coding-standards split-by-responsibility rule.

### Alternative B: Separate `LiveKeys` unit, session owns its lifecycle (chosen)
- **Approach**: a small actor `LiveKeys` that, given a `VialClient`, runs unlock flow and the poll loop and reports through callbacks. `SessionCore` creates it on connect, cancels it on close, asks it to lock before `beforeYield` closes the device, and forwards its events. Pure pieces (reply parsing, bitmap decode, diff, pacing decision) are separate functions.
- **Pros**: `SessionCore` only gains lifecycle wiring; the loop, unlock flow and pacing are testable against `FakeVialDevice` with no session; the device single-owner rule is kept because the session still closes the device.
- **Cons**: one more cross-actor hand-off (session ↔ live), so cancellation and "lock before close" ordering need explicit tests.
- **Why chosen**: smallest change to the working session, clear responsibilities, testable.

### Alternative C: Timer-driven polling on the main thread
- **Approach**: a repeating `Timer`/`DispatchSourceTimer` fires requests.
- **Pros**: trivially simple pacing.
- **Cons**: breaks "no HID on the main thread" and "no timers while nothing changes"; back-to-back requests on BLE cannot be timer-paced (reply-paced is required).
- **Why not chosen**: contradicts the performance rules.

## Agreed Approach

Alternative B. `LiveKeys` is a separate off-main-thread unit owned by the session. The session decides when live may run (connected, not paused, not yielded, visible, awake, screen unlocked) and the unit does the work. Held keys reach the views through a per-key observable store, so a press redraws one key view only, not the whole keyboard. Rationale: it satisfies every constraint in the issue and the performance budget with the least change to `SessionCore`.

## Key Decisions

- **Unlock flow ownership.** The menu item/hotkey call `session.beginUnlock()`; the session starts it only when connected, locked and not paused. `cancelUnlock()` stops the unlock polling; `FE 08` is not sent on cancel (nothing was unlocked). Prompt content and countdown come from session updates; the prompt window is app-shell code.
- **Live entry on connect.** After identify, read `FE 05`; unlocked → start polling silently. Locked → stay cached. Any `FE 05` failure → stay cached, no error UI.
- **Pacing.** USB: at most 60 Hz (a minimum 1/60 s between request starts). BLE: next request as soon as the reply arrives (~32 Hz). The transport kind already known to the session picks the cap. One request in flight always (the transport gate already serialises).
- **Diffs.** The loop compares each decoded pressed set with the previous one and emits only changes; unchanged polls produce no main-thread work.
- **Mid-session lock detection.** A poll where the unlock status says locked (checked on a low-frequency cadence, e.g. every N polls, or on any failure/timeout run) ends live and returns to cached silently. Exact cadence is left to the builder. Timeouts while polling count as lost link and are handled by the existing unplug/refresh path, not by retry storms.
- **Lock on exit.** `FE 08` on app quit (`applicationWillTerminate`, which must wait for it, bounded by a short timeout) and in the yield path before `beforeYield`/close, for both Entropy and manual pause. Not on sleep, hide, unplug, or a device switch (the device is gone or still ours to resume).
- **Pausing polling.** The app shell tells the session about "ghost hidden", system sleep/wake and screen lock/unlock (`NSWorkspace` and distributed notifications, no timers); the session stops the loop and resumes it. Resuming first re-checks `FE 05` (the keyboard may have locked during sleep) before polling.
- **Menu text** while locked: "Live keys: off — Unlock…". Unlock hotkey is a new `HotkeyAction` with no default binding (consistent with other optional actions).
- **Unlock prompt legends** come from the cached layer 0 for the unlock key positions; a missing legend falls back to "row,col".
- **Rendering of a held key.** A new per-key `pressed` flag in `KeyView` input; highlight is a fill/border change using the existing look; no animation.
- **Specs touched.** New capability `live-keys`; deltas on `vial-protocol` (new commands, matrix decode, "No writes" wording), `keyboard-session` (live mode, lock on yield/quit, poll pausing, "No main-thread HID" and "Yield hook" amendments), `overlay-app-shell` (menu item, hotkey, prompt, held-key rendering).

## Open Questions

- None blocking. Builder calls: poll-pacing constants, how often to recheck lock state while polling, prompt window visuals, and whether quit waits up to ~300 ms for `FE 08` (proposed) or fires it best-effort.
