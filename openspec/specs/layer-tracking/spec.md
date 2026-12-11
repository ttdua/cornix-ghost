# layer-tracking Specification

## Purpose

Infers the active layer in live mode from the layer keys the user presses, following QMK's press-time resolution, since the firmware does not report it. Covers the pure layer state machine (momentary, toggle, one-shot, layer-tap and tap-toggle keys), the legends held keys keep, the single hold timer, Reset Layer, and the documented blind spots.

## Requirements

### Requirement: Layer state machine
`LayerTracker` SHALL be a pure state machine whose input is matrix diffs, the keymap and a monotonic instant, and whose output is the active layer and, per held key, the layer it was pressed on. The default layer is 0 and `DF(n)` sets it. The active layer SHALL be the highest of the default layer and every layer that is on (as QMK does), so a default layer above a held momentary layer wins. When one diff holds several changes, the tracker MUST process releases first, then presses in matrix order. A layer key whose target layer is not in the layout MUST be ignored. The tracker MUST NOT read a clock, run a timer or do I/O itself.

#### Scenario: Starts at base
- **WHEN** a tracker has seen no key
- **THEN** the active layer is 0

#### Scenario: DF changes the default
- **WHEN** a `DF(2)` key is pressed and released
- **THEN** the active layer is 2 and stays 2 with nothing held

#### Scenario: Highest layer wins
- **WHEN** `MO(1)` and `MO(3)` are held together
- **THEN** the active layer is 3

#### Scenario: Default layer above a momentary layer
- **WHEN** `DF(2)` was pressed and `MO(1)` is held
- **THEN** the active layer is 2

#### Scenario: Release before press in one diff
- **WHEN** one diff releases `MO(1)` and presses a plain key
- **THEN** the plain key is resolved with `MO(1)` already off

### Requirement: Press-time resolution
A key's action SHALL be resolved when it is pressed, through the active layers from the top, falling through `KC_TRNS`, and its release MUST undo exactly what its press did, whatever the active layer is at release.

#### Scenario: Transparent fall-through
- **WHEN** `MO(1)` is held and a position is `KC_TRNS` on layer 1 and `MO(2)` on layer 0, and that position is pressed
- **THEN** the pressed key acts as `MO(2)` and the active layer is 2

#### Scenario: Release undoes the press
- **WHEN** `MO(1)` is held, key X is pressed (a plain key on layer 1) and `MO(1)` is released first, then X
- **THEN** the active layer is 0 after the first release and the release of X changes no layer

### Requirement: Momentary and toggle layers
`MO(n)` SHALL turn layer n on while held. `TG(n)` MUST toggle layer n on press and ignore its release. `TO(n)` MUST clear every toggled and one-shot layer and turn n on; a momentary layer still held is left to its own release. These layer changes MUST NOT depend on any hold time.

#### Scenario: MO hold
- **WHEN** `MO(1)` is pressed and later released
- **THEN** the active layer is 1 while held and 0 after

#### Scenario: TG toggles
- **WHEN** `TG(2)` is pressed and released twice
- **THEN** the active layer is 2 after the first press and 0 after the second press

#### Scenario: TO clears to base plus n
- **WHEN** layers 1 (toggled) and a one-shot layer are on and `TO(3)` is pressed
- **THEN** only layer 3 is on besides the default layer

### Requirement: One-shot layer
`OSL(n)` SHALL turn layer n on at press. Layer n MUST stay on until the next non-modifier key has been released, then turn off. If `OSL(n)` is still held it MUST act as `MO(n)` and turn layer n off at its own release. Plain modifier keycodes (left/right Ctrl, Shift, Alt, GUI) and one-shot modifiers MUST NOT consume the one-shot layer, while a key with a modifier wrapper such as `LGUI(C)` does; any other key, including another layer key, consumes it when released.

#### Scenario: Tap then key
- **WHEN** `OSL(1)` is tapped, then a plain key is pressed and released
- **THEN** the active layer is 1 until that key is released, then 0

#### Scenario: Modifier does not consume
- **WHEN** `OSL(1)` is tapped, then a Shift key is pressed and released
- **THEN** layer 1 is still on

#### Scenario: Held OSL
- **WHEN** `OSL(1)` is held, a plain key is pressed and released, then `OSL(1)` is released
- **THEN** layer 1 is on until `OSL(1)` is released

### Requirement: Layer tap and tap toggle
`LT(n,kc)` SHALL turn layer n on when it has been held for 200 ms or when another key is pressed while it is held, whichever is first (the second condition is an intentional approximation of QMK's hold-on-other-key-press); released before either, it is a tap and MUST NOT change any layer, and released after it became a hold, layer n MUST turn off. `TT(n)` SHALL act as `MO(n)` from its press until its release and MUST toggle layer n after 5 consecutive taps, a tap being a press released within 200 ms and each press starting within 200 ms of the previous release; while layer n is toggled on, a tap sequence of 5 toggles it off again and a single tap changes nothing. Only `LT` has a hold threshold: the tracker MUST report the instant of the next pending `LT` threshold, or none, and `TT` MUST NOT create one.

#### Scenario: LT tap
- **WHEN** `LT(1,KC_A)` is pressed and released after 100 ms with no other key
- **THEN** no layer changes and no deadline remains

#### Scenario: LT hold
- **WHEN** `LT(1,KC_A)` is pressed and the tracker is advanced to 200 ms later with it still held
- **THEN** the active layer is 1

#### Scenario: LT release after hold
- **WHEN** `LT(1,KC_A)` has become a hold and is released
- **THEN** layer 1 turns off

#### Scenario: LT interrupted
- **WHEN** `LT(1,KC_A)` is held 50 ms and another key is pressed
- **THEN** the active layer is 1 and the other key is resolved on layer 1

#### Scenario: TT toggles after five taps
- **WHEN** `TT(2)` is tapped five times in quick succession
- **THEN** layer 2 stays on after the fifth release

#### Scenario: TT single tap while toggled
- **WHEN** layer 2 is toggled on by `TT(2)` and `TT(2)` is tapped once
- **THEN** layer 2 stays on after the tap

#### Scenario: TT held
- **WHEN** `TT(2)` is held
- **THEN** layer 2 is on until release and no deadline is reported

### Requirement: Tracked layer shown in live mode
While live, the ghost SHALL show the tracked active layer and MUST redraw only keys whose resolved legend changed. A key that is held SHALL keep the legend of the layer it was pressed on until released, even after the active layer changed.

#### Scenario: Layer follows MO
- **WHEN** live and `(3,4)` (`MO(1)` in the fixture) is held
- **THEN** layer 1 is shown, `(0,1)` resolves to its layer 1 legend (`0x21F`) and, after release, layer 0 is shown with `(0,1)` back to `Q`

#### Scenario: Held key keeps its legend
- **WHEN** live, `MO(1)` is held, `(0,1)` is pressed, then `MO(1)` is released first
- **THEN** `(0,1)` keeps its layer 1 legend until it is released

#### Scenario: Transparent key in the fixture
- **WHEN** `(3,0)` (`KC_TRNS` on layer 1 of the fixture, left Ctrl `0xE0` on layer 0) is resolved while layer 1 is tracked
- **THEN** it shows the layer 0 legend dimmed

### Requirement: Hold deadline timer
While no `LT` key awaits its hold threshold, no timer SHALL exist for the tracker. When one does, exactly one one-shot timer SHALL fire on the main thread at the tracker's deadline to apply the threshold, and it MUST be cancelled when the key is released, the deadline clears or live stops. Idle MUST include no pending timer.

#### Scenario: No timer at idle
- **WHEN** live with no `LT` held
- **THEN** no timer or task is pending for the tracker

#### Scenario: Timer applies the threshold
- **WHEN** an `LT` key is held for 200 ms with no other event
- **THEN** the shown layer becomes the `LT` layer without another poll diff

#### Scenario: Release cancels
- **WHEN** the `LT` key is released before 200 ms
- **THEN** the pending timer is cancelled

### Requirement: Reset Layer
**Reset Layer** (menu item and the hotkey action `baseLayer`) SHALL clear the tracker's default, toggled, one-shot and momentary layers and show layer 0, in live and cached mode. It MUST keep the diff baseline, so a key still physically held does not turn its layer back on until it is released and pressed again; the baseline is cleared only when live stops. The tracker MUST also reset whenever live stops (lock, pause, yield, unplug, device switch, suspension).

#### Scenario: Reset while live
- **WHEN** live with `TG(2)` on and Reset Layer runs
- **THEN** layer 0 is shown and the tracker holds no toggled layer

#### Scenario: Reset while a layer key is held
- **WHEN** live with `MO(1)` held and Reset Layer runs, a later poll still reports `MO(1)` held, then it is released
- **THEN** layer 0 stays shown through all three and the release changes nothing

#### Scenario: Resume with a layer key held
- **WHEN** polling resumes after suspension with `MO(1)` still held
- **THEN** the diff republishes it as pressed and layer 1 is shown

#### Scenario: Live stops
- **WHEN** live with layer 1 tracked and the session returns to cached mode
- **THEN** the tracker is at base and layer 0 is shown

#### Scenario: Hotkey keeps its ID
- **WHEN** the Reset Layer hotkey fires
- **THEN** the same action as the `baseLayer` shortcut runs

#### Scenario: Shortcuts window label
- **WHEN** the Shortcuts window is opened
- **THEN** the `baseLayer` action reads "Reset layer".

### Requirement: Known blind spots documented
The README SHALL list the layers the tracker cannot see: layers changed by macros, combos or tri-layer, and taps shorter than one poll, and SHALL name Reset Layer as the remedy.

#### Scenario: README
- **WHEN** the README is read
- **THEN** it lists those blind spots and Reset Layer
