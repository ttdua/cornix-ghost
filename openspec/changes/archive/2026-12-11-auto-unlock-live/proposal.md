## Why

Today a locked keyboard stays in cached mode until the user picks Unlock… in the menu, so the app is not usable the moment it opens. The goal is to open it and use it: the app starts the Vial unlock flow itself on connect, shows the "Hold A + S" hint inside the ghost instead of a separate dialog, and still locks the keyboard on quit.

## What Changes

**Opt-in live mode**
- From: a locked keyboard stays cached; the session never sends `FE 06` on its own.
- To: on connect, a locked keyboard that is not paused starts the unlock flow at once; decline or failure falls back to cached quietly.
- Reason: live keys work immediately after the single hold Entropy research shows to be the floor.
- Impact: non-breaking; the menu Unlock… still retries.

**Unlock prompt**
- From: a floating panel with the legends, countdown and Cancel.
- To: the ghost's centre gap (HUD pill, or placeholder canvas without layout) shows "Hold A + S" and the countdown; no panel, no Cancel.
- Reason: no extra dialog; the interface follows the keyboard.
- Impact: user cancel is removed (the "Cancel" scenario of "Unlock flow" now covers the session stopping the flow); the flow ends by success, decline or failure.

**Lock on exit**
- From: the app sends `FE 08` when it quits.
- To: a normal quit leaves the keyboard unlocked by default, so the next launch goes live with no hold; a menu toggle **Lock Keyboard on Quit** (stored, default off) restores the lock on quit; Entropy yield always locks.
- Reason: the unlock hold cannot be automated, so keeping the keyboard unlocked is the only way to launch straight into live keys.
- Impact: security trade-off (while unlocked, other programs can write the keymap and read the matrix), accepted by the user, documented in README.

Also: Entropy and firmware research recorded in `docs/design.md`; README explains why one unlock hold is required and what the app does about it. Dropped from issue #14 by decision: the "Unlock automatically" setting.

## Capabilities

### New Capabilities

### Modified Capabilities
- `live-keys`: "Opt-in live mode", "Unlock flow", "Unlock prompt", "Lock on exit and yield", "Lock robustness" and "Live menu item and hotkey" (new toggle) change.

## Impact

`LiveKeys.swift`, `LiveCoordinator.swift`, `SessionCore.swift`, `KeyboardSession.swift` (auto start, drop cancel), `GhostView.swift`, `HUDView.swift`, `UnlockPrompt.swift`, `AppDelegate.swift`, removal of `UnlockPromptController.swift`, tests, `docs/design.md`, `README.md`. No dependencies, no keymap writes.
