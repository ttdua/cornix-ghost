## ADDED Requirements

### Requirement: Display modes
The app SHALL offer five display modes in the Display menu and the settings: Full Layout, Only Off the Base Layer, Light Show, Light Show + Off-Base Layers and HUD (Layer Name Only). The mode SHALL be persisted and switching it SHALL take effect at once, without a restart, through the same cap-level fade as any other change. A fresh install, and a stored value that is not a mode, SHALL get Light Show + Off-Base Layers. A stored `panel` (written by earlier builds, including as their default) SHALL be read as Full Layout and a stored `hud` as HUD. The resulting mode SHALL be saved back in every case. The "Next display mode" shortcut SHALL step through the five modes in the menu order and wrap.

#### Scenario: Fresh install default
- **WHEN** the app starts with no stored display mode
- **THEN** the mode is Light Show + Off-Base Layers and the menu checks it

#### Scenario: Old panel value migrates
- **WHEN** the stored mode is `panel`
- **THEN** the mode is Full Layout and `fullLayout` is stored

#### Scenario: Old hud value kept
- **WHEN** the stored mode is `hud`
- **THEN** the mode is HUD

#### Scenario: Unknown value
- **WHEN** the stored mode is not one of the five
- **THEN** the mode is Light Show + Off-Base Layers and it is stored

#### Scenario: Switch without restart
- **WHEN** the user picks another mode in the menu
- **THEN** the overlay shows that mode at once and the choice is stored

#### Scenario: Next display mode wraps
- **WHEN** the mode is HUD and the "Next display mode" shortcut runs
- **THEN** the mode is Full Layout

### Requirement: Key board visibility rules
The opacity of the key caps (the cap level) SHALL be a pure function of the mode, whether the shown layer is the base layer (layer 0), whether any key is held, whether the show/hide hotkey is held (peek), whether edit mode is on, and the two settings below. The glow layer MUST NOT depend on it: press effects and ripples draw in every mode that shows the board. Idle means no key is held (a fading tail does not count) and the hotkey is not held. The cap level SHALL be 1 while editing or peeking whenever the board is drawn (not the HUD pill); otherwise per mode: Full Layout 1 off the base layer, 1 on the base layer when a key is held, and on the base layer when idle 0.25 if `Dim on base layer` is on, else 1; Only Off the Base Layer 1 off the base layer and 0 on it; Light Show 0 on every layer, or 0.12 when `Show base layer ghost` is on; Light Show + Off-Base Layers 0.3 off the base layer, and 0 on the base layer, or 0.12 when `Show base layer ghost` is on. HUD draws no board except while peeking.

#### Scenario: Full Layout table
- **WHEN** the mode is Full Layout and the shown layer, held state and `Dim on base layer` vary
- **THEN** the cap level is 1 off the base layer, 1 on the base layer with a key held, 0.25 on the base layer when idle with dimming on, and 1 when idle with dimming off

#### Scenario: Only Off the Base Layer table
- **WHEN** the mode is Only Off the Base Layer
- **THEN** the cap level is 0 on the base layer and 1 on any other layer, whether or not a key is held

#### Scenario: Light Show table
- **WHEN** the mode is Light Show
- **THEN** the cap level is 0 on every layer, and 0.12 on every layer when `Show base layer ghost` is on

#### Scenario: Light Show with off-base ghost table
- **WHEN** the mode is Light Show + Off-Base Layers
- **THEN** the cap level is 0 on the base layer (0.12 with `Show base layer ghost`) and 0.3 on any other layer

#### Scenario: Peek and edit force the board
- **WHEN** the show/hide hotkey is held, or edit mode is on in a mode other than HUD
- **THEN** the cap level is 1

#### Scenario: HUD in edit mode
- **WHEN** the mode is HUD and edit mode is on
- **THEN** the HUD pill is shown for editing and no board is drawn

#### Scenario: HUD peek
- **WHEN** the mode is HUD and the show/hide hotkey is held
- **THEN** the full board is shown and the HUD pill is not

### Requirement: Base layer ghost and base dimming settings
The app SHALL provide `Show base layer ghost` (default off) and `Dim on base layer` (default on) as persisted settings, shown as menu items under Display. `Show base layer ghost` SHALL apply only to the two Light Show modes and `Dim on base layer` only to Full Layout; each item MUST be disabled while another mode is selected.

#### Scenario: Defaults
- **WHEN** the app starts with no stored settings
- **THEN** `Show base layer ghost` is off and `Dim on base layer` is on

#### Scenario: Items enabled per mode
- **WHEN** the mode is Light Show
- **THEN** `Show base layer ghost` is enabled and `Dim on base layer` is disabled

#### Scenario: Persisted
- **WHEN** the user turns `Show base layer ghost` on and restarts the app
- **THEN** it is still on

### Requirement: Off-base layer ghost
In Light Show + Off-Base Layers, while the shown layer is not the base layer, the board SHALL show that layer's keys at the ghost level (0.3), and in every mode that shows caps a key SHALL be drawn as the key cap logic specifies: a key SHALL be tinted with the colour of its target layer when it is a layer key and with the shown layer's colour when it has its own assignment, and a key that falls through (`KC_TRNS`) SHALL stay uncoloured. The key cap logic MUST NOT change per mode.

#### Scenario: Held layer key
- **WHEN** the mode is Light Show + Off-Base Layers and `MO(1)` is held in live mode
- **THEN** layer 1's keys appear at the ghost level, the keys with their own layer 1 assignment tinted with layer 1's colour, and the `KC_TRNS` keys uncoloured

#### Scenario: Release
- **WHEN** the layer key is released
- **THEN** the ghost fades out and the board is empty again on the base layer

#### Scenario: Cached mode stepping
- **WHEN** the mode is Light Show + Off-Base Layers, no keys are live and the user steps to layer 2
- **THEN** layer 2 appears at the ghost level, and stepping back to layer 0 hides it

### Requirement: Layer fade
A change of the cap level SHALL animate over 0.25 s with an ease-in-out curve, and the animation MUST stop by itself when it ends. A change of mode or of a setting changes the level through the same path, so it starts at once and animates the same way. With the level unchanged no timer, animation or redraw MAY run.

#### Scenario: Fade duration
- **WHEN** the cap level changes from 0 to 0.3
- **THEN** the animation lasts 0.25 s

#### Scenario: Idle does nothing
- **WHEN** the cap level has not changed for a minute
- **THEN** no timer or animation runs

### Requirement: Any-key-held signal
The model SHALL expose whether any key is held as a value that changes only when the pressed set goes from empty to non-empty or back, so a press while another key is held MUST NOT re-evaluate the board or the cap layer.

#### Scenario: First press and last release
- **WHEN** one key is pressed and released
- **THEN** the signal changes twice, once at each edge

#### Scenario: Second key
- **WHEN** a key is pressed while another is held
- **THEN** the signal does not change

### Requirement: HUD placement and size
In HUD mode the pill SHALL be drawn at its own stored placement and scale, separate from the board's placement. Edit mode SHALL move and resize the HUD, and the placement SHALL persist across restarts. Holding the show/hide hotkey SHALL peek at the full board.

#### Scenario: HUD placement persists
- **WHEN** the user moves the HUD in edit mode and restarts the app in HUD mode
- **THEN** the HUD is at the stored placement

#### Scenario: Board placement unchanged
- **WHEN** the user switches from HUD to Full Layout
- **THEN** the board is at its own stored placement, not the HUD's

### Requirement: Nothing to show
When the cap level is 0 and no key is held, fading or rippling, the overlay SHALL draw no pixels: the panel stays on screen as an empty, transparent, click-through window (so a press can light a key at once and no timer is needed to hide it), with no background and no border. The status texts (unlock hint, paused badge, edit hints, placeholder) SHALL still show in every mode.

#### Scenario: Empty board
- **WHEN** the mode is Light Show, no key is held and no effect runs
- **THEN** the overlay draws no key cap and no glow

#### Scenario: Status still visible
- **WHEN** the connection is paused in Light Show
- **THEN** the paused badge is still shown

### Requirement: Display policy tests
The cap level, the overlay opacity and the any-key-held signal SHALL be pure functions or values that `swift test` covers without a window or a clock: a table per mode of (shown layer, any key held, hotkey held, settings) to the cap level, and the opacity precedence of the Hover fade.

#### Scenario: Tables run headless
- **WHEN** `swift test` runs
- **THEN** it includes the per-mode cap-level tables, the layer-fade duration and the HUD placement persistence tests, with no window created
