## 1. Layer action decoding

Blocked by: none

- [x] 1.1 Add `LayerAction` decoding of QMK v6 keycodes (`MO/TG/TO/DF/OSL/LT/TT`, plain-modifier and `OSM` detection), sharing the ranges of `KeycodeLegends`, with tests
- [x] 1.2 Test decoding against the real keymap fixture (`(3,4)` is `MO(1)`)

## 2. LayerTracker state machine

Blocked by: 1

- [x] 2.1 Implement `LayerStack` (default, momentary, toggled, one-shot sets; highest-layer rule; layers outside the layout ignored) with tests
- [x] 2.2 Implement `LayerTracker` core: press-time resolution through `KC_TRNS`, release-undo, release-before-press ordering, baseline kept on reset
- [x] 2.3 Add `TG`, `TO`, `DF` and `OSL` rules with tests
- [x] 2.4 Implement `LayerTapTiming` and wire `LT` (200 ms hold, interrupt, tap, release after hold; deadline) and `TT` (momentary, 5-tap toggle, no deadline), with tests using injected instants
- [x] 2.5 Add the real-keymap tests from the issue (MO(1) hold, held key keeps legend, `KC_TRNS` fall-through)

## 3. Live wiring in GhostModel

Blocked by: 2

- [x] 3.1 Feed `.keys` diffs to the tracker in live mode, set `layerIndex` from it, and reset the tracker on `.cached` and every live stop
- [x] 3.2 Resolve held keys with their press-time layer so only keys whose legend changed redraw
- [x] 3.3 Add `LayerHoldTimer` (single main-actor one-shot task, injectable sleep and clock; start on deadline, cancel on release or live stop) and wire it, with tests
- [x] 3.4 Gate next/previous to cached mode; make `resetLayer()` clear the tracker in both modes

## 4. Reset Layer UI and docs

Blocked by: 3

- [ ] 4.1 Rename Base Layer to Reset Layer in the menu, Shortcuts window title and detail, keeping the `baseLayer` ID, with tests
- [ ] 4.2 Expose the menu title as a testable constant and test it
- [ ] 4.3 Update README: layer following, Reset Layer, blind spots list

## 5. Whole-app performance check

Blocked by: 4

- [ ] 5.1 Run the final performance check (idle under 30 MiB and ~0 % CPU, cached and live, USB and BLE) and record results for verify
- [ ] 5.2 By hand on the Cornix: the four thumb `MO` keys switch the shown layer instantly over USB and without noticeable delay over BLE
