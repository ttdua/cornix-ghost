## Why

Cached mode shows the layout but not what the user is pressing. Vial only reports key state while the keyboard is unlocked, so live highlighting needs an unlock flow. It must be opt-in: the app never nags, never unlocks by itself, and never leaves the keyboard unlocked after it quits or steps aside for Entropy. The sync and Entropy-yield changes are in place, so the live layer can now be added on top of them.

## What Changes

- Add the Vial unlock and matrix commands (`FE 05/06/07/08`, `02 03`) with pure parsing and matrix-bitmap decode.
- On connect: already unlocked → live silently; locked → cached mode, menu shows "Live keys: off — Unlock…". Nothing starts unlock but the user.
- **Unlock…** (menu item and hotkey) starts unlock and shows a small prompt with the unlock keys' legends and the countdown; Cancel closes it.
- A polling loop off the main thread (one request in flight, ≤ 60 Hz on USB, reply-paced on BLE) sends only key diffs; held keys light up and a press or release redraws only that key.
- Lock (`FE 08`) on app quit and just before yielding to Entropy or a manual pause; not on sleep or hide. Polling stops while the ghost is hidden, the Mac sleeps or the screen is locked, and resumes without the user.
- A keyboard that locks mid-session silently returns to cached mode.

**Yield hook**
- From: the hook "MUST send no HID traffic through it" and the session sends no write commands.
- To: the session sends `FE 08` just before the hook runs; the hook stays a no-op by default.
- Reason: lock on yield is required, and the session already owns the yield point.
- Impact: non-breaking.

**No writes to the keymap**
- From: only read commands are sent.
- To: unlock, lock and matrix commands are also sent; none writes the keymap.
- Impact: non-breaking.

**Out of scope**: following layers from layer keys (next change); the shown layer stays the cached-mode layer.

## Capabilities

### New Capabilities
- `live-keys`: opt-in unlock flow, live entry on connect, key-state polling and diffs, lock on exit, suspension of polling, held-key highlighting.

### Modified Capabilities
- `vial-protocol`: new unlock, lock and matrix commands and parsing; "No writes to the keymap" wording.
- `keyboard-session`: "No main-thread HID" also covers live-mode and key diffs; "Yield hook" no longer forbids HID traffic (the session locks before the hook).
- `overlay-app-shell`: "Idle performance budget" counts live-with-no-keys as idle for the main thread; "No ZSA-specific code" admits unlock, lock and matrix traffic; "Keyboard-dependent features deferred" admits the Live keys item (idle dimming, hold-action and LED-color items stay absent). The Unlock… hotkey and prompt are specified in `live-keys`.

## Impact

- Code: `VialProtocol`, `VialClient`, new `LiveKeys` unit, `KeyboardSession` (`SessionCore`), `GhostModel`, `KeyView`, `GhostVisibility`, `Hotkey`, `AppDelegate`, a new prompt window.
- Tests: `FakeVialDevice` learns the new commands; new unit tests for parsing, decode, state transitions, lock on quit and yield.
- No new dependencies, no keymap writes, no new permissions.
