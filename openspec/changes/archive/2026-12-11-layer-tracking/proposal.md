## Why

The keyboard firmware never reports its active layer, so in live mode the ghost keeps showing the layer the user last stepped to by hand while the real keyboard switches layers under their thumbs. Live keys already work, which makes the wrong legends the most visible remaining gap. Inferring the layer from the layer keys the user presses, as QMK resolves them, lets the ghost follow the keyboard with no firmware change.

## What Changes

- New `LayerTracker`: a pure state machine that turns matrix diffs, the keymap and time into the active layer and the legend each held key was pressed with (`MO`, `TG`, `TO`, `DF`, `OSL`, `LT`, `TT`, `KC_TRNS` fall-through).
- In live mode the ghost shows the tracked layer; held keys keep their press-time legend.
- A single one-shot timer exists only while an `LT` key is held, to apply the 200 ms hold threshold without another event.

**Layer actions while live**
- From: next, previous and base-layer actions step a manually chosen layer.
- To: in live mode only Reset Layer (the former Base Layer action, menu and hotkey) acts and clears the tracker to base; next and previous do nothing. Cached mode is unchanged.
- Reason: the tracked layer is the truth in live mode and must not be overwritten by hand, but the user needs an escape hatch when it drifts.
- Impact: non-breaking; the hotkey ID stays `baseLayer`.

**Tracker reset**
- From: leaving live clears highlights only.
- To: leaving live also resets the tracker to base.
- Impact: non-breaking.

This change also runs the final whole-app performance check (recorded in verify) and documents the known blind spots in the README.

## Capabilities

### New Capabilities
- `layer-tracking`: layer inference from layer keys in live mode, held-key legends, the hold timer, and Reset Layer.

### Modified Capabilities
- `layout-view`: "Cached-mode layer stepping" now states that the actions apply in cached mode only, with Reset Layer as the live-mode base action.
- `live-keys`: "Highlight reset" also resets the layer tracker.
- `overlay-app-shell`: "Idle performance budget" names the hold timer as the only timer, absent while idle.
- `keyboard-session`: "No main-thread HID" gains one exception, the one-shot `LT` hold timer on the main thread.

## Impact

- Code: new `LayerTracker.swift`; `GhostModel` (live wiring, per-key press-time legends, stepping gate), `KeycodeLegends` neighbours for layer-action decoding, `AppDelegate`/`Hotkey`/`ShortcutActions` labels, `README.md`.
- Tests: new `LayerTrackerTests`, additions to `GhostModelLiveTests`, `ShortcutTests`.
- No new dependency, no keyboard writes, no change to the HID protocol or polling.
