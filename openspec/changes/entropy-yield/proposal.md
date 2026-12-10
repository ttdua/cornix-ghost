## Why

Cornix Ghost already stays off the keyboard while Entropy runs, but the user cannot yield it to other Vial configurators (Vial desktop, vial.rocks), the overlay gives no hint that it is paused, and the session has no place to send a lock command before releasing the device. Issue #4 asks for all three, and the lock seam is needed before the unlock change.

## What Changes

**Manual Pause / Resume**
- From: the session pauses only while Entropy runs.
- To: a menu item toggles a manual pause with the same effect (device closed, no HID, cache shown); Resume reconnects and refreshes.
- Reason: other configurators compete for the keyboard the same way Entropy does.
- Impact: non-breaking; the pause is not persisted.

**Paused badge**
- From: only the menu status line says the ghost is paused.
- To: the overlay shows a small text badge "Paused — Entropy is open" or "Paused" while paused.
- Impact: non-breaking; no timer or animation.

**Yield seam**
- From: the session closes the device without a hook.
- To: an optional `beforeYield` hook receives the open device just before it is closed on entering a pause; the default does nothing.
- Impact: internal only; no HID traffic is added.

The Entropy gate (close on launch, reconnect and refresh on quit, start paused) is already specified and implemented; its scenarios do not change, except that the refresh on quit is skipped while the manual pause is set.

## Capabilities

### New Capabilities

### Modified Capabilities
- `keyboard-session`: adds the manual pause requirement and the yield hook; the Entropy gate no longer refreshes on quit while manually paused; Reload Layout is disabled in both paused states; Connection status gains the "Paused" line; Hide When Unplugged also covers the manual pause.
- `overlay-app-shell`: the allowed keyboard menu items now include Pause / Resume; the overlay shows the paused badge.

## Impact

`KeyboardSession` and `ConnectionState` (new `pausedManually` case), `GhostVisibility` (status text, reload and placeholder rules), `GhostView` (badge), `AppDelegate` (menu item and action), and the unit tests of the session and visibility rules. No new dependency, no settings or cache format change.
