## Context

`SessionCore` (an actor in `KeyboardSession.swift`) already holds `entropyRunning` and `evaluate()`: when Entropy runs it closes the connection and reports `.pausedForEntropy`. `EntropyWatcher` is a protocol with a fake in tests. `GhostVisibility` maps `ConnectionState` to menu text and rules; `GhostView` draws the layout and layer badge; `AppDelegate` builds the menu.

## Goals / Non-Goals

**Goals:**
- A manual pause that reuses the Entropy yield path, with an exact status per reason.
- A paused badge on the overlay.
- A hook the next change can use to send a lock command before the device closes.

**Non-Goals:**
- Sending any HID traffic from the hook, unlock, polling.
- Persisting the manual pause.

## Decisions

1. **`ConnectionState.pausedManually`.** A separate case keeps status and badge text exact without a second flag in every consumer. Entropy wins when both apply, so the state is `pausedForEntropy` then. Alternative: one paused case plus a reason flag; rejected because consumers would need two values.
2. **Session input `setPaused(Bool)`.** A new `SessionEvent.pause(Bool)` sets `manualPause` in `SessionCore`; `evaluate()` treats `entropyRunning || manualPause` as paused and picks the state from them. `KeyboardSession.setPaused(_:)` sends the event, like `reload()`. Leaving the last reason falls through to the normal connect path, which already identifies and refreshes. The flag lives only in the actor, so it is not persisted and a new run starts unpaused.
3. **Menu state.** The menu needs to know whether the manual pause is on, also while Entropy wins. `AppDelegate` keeps a main-actor `isManuallyPaused` that it flips in the action and passes to `setPaused`; the title is "Pause" or "Resume" from it. The item is always enabled.
4. **`beforeYield` hook.** `KeyboardSession.init` takes `beforeYield: @escaping @Sendable (VialDevice) async -> Void = { _ in }`. `SessionCore.closeConnection()` is used for every close, so the hook is called from a new `yield()` step in `evaluate()`'s paused branch only: if a connection is open, await the hook with its device, then close. It is not called on unplug, device switch or `shutdown()`; the lock-on-quit path belongs to the next change. The hook runs on the actor's executor; implementations must not block the main thread.
5. **Badge.** `GhostVisibility.pausedBadgeText(_:)` returns the text for the two paused states and nil otherwise. `GhostView` draws it as a small text directly under the layer name, which sits in the centre gap when a layout is drawn and is centred on the placeholder canvas otherwise. The view reads `model.connection`, so it redraws only when the state changes.
6. **Reload and placeholder rules** keep their current form: `reloadEnabled` is false for both paused states, and the placeholder rule already treats any non-connected state alike.

## Risks / Trade-offs

- [The hook can stall a yield] → it is awaited before `close()`, so a slow hook delays release. Mitigation: the default does nothing; the next change owns a timeout.
- [The hook is awaited before the read job is cancelled, so a read can still send HID while it runs] → harmless while the default does nothing; the next change must cancel or serialize the job first.
- [Manual pause while no device is attached] → no device is open, so nothing to close; the state still shows "Paused" and plugging in does not open the device until Resume.
- [Both reasons end at different times] → the state changes only when the last reason clears; covered by a test.
