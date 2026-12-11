# display-modes Specification

## Purpose

The five display modes of the ghost (Full Layout, Only Off the Base Layer, Light Show, Light Show + Off-Base Layers, HUD), what each draws, the base layer ghost setting, the legend of lit keys, the layer fade and the HUD position.

## Requirements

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
The visibility of the key caps (the cap level) SHALL be a pure function of the mode, whether the shown layer is the base layer (layer 0), whether the show/hide hotkey is held (peek), whether edit mode is on, and `Show base layer ghost`. The cap level is only ever 0 (hidden) or 1 (drawn at the overlay opacity): no mode MAY draw caps at a reduced level, so only the hover fade and the Opacity setting change how opaque the overlay is. The glow layer MUST NOT depend on it. The cap level SHALL be 1 while editing or peeking whenever the board is drawn (not the HUD pill); otherwise per mode: Full Layout 1; Only Off the Base Layer 1 off the base layer and 0 on it; Light Show 0, or 1 when `Show base layer ghost` is on; Light Show + Off-Base Layers 1 off the base layer, and on the base layer 0, or 1 when `Show base layer ghost` is on. HUD draws no board except while peeking.

#### Scenario: Full Layout
- **WHEN** the mode is Full Layout
- **THEN** the cap level is 1 on every layer, idle or not

#### Scenario: Only Off the Base Layer table
- **WHEN** the mode is Only Off the Base Layer
- **THEN** the cap level is 0 on the base layer and 1 on any other layer

#### Scenario: Light Show table
- **WHEN** the mode is Light Show
- **THEN** the cap level is 0 on every layer, and 1 on every layer when `Show base layer ghost` is on

#### Scenario: Light Show with off-base layers table
- **WHEN** the mode is Light Show + Off-Base Layers
- **THEN** the cap level is 0 on the base layer (1 with `Show base layer ghost`) and 1 on any other layer

#### Scenario: Peek and edit force the board
- **WHEN** the show/hide hotkey is held, or edit mode is on in a mode other than HUD
- **THEN** the cap level is 1

#### Scenario: HUD in edit mode
- **WHEN** the mode is HUD and edit mode is on
- **THEN** the HUD pill is shown for editing and no board is drawn

#### Scenario: HUD peek
- **WHEN** the mode is HUD and the show/hide hotkey is held
- **THEN** the full board is shown and the HUD pill is not

### Requirement: Base layer ghost setting
The app SHALL provide `Show base layer ghost` (default off) as a persisted setting, shown as a menu item under Display. It SHALL apply only to the two Light Show modes, and the item MUST be disabled while another mode is selected. There is no setting that dims the board.

#### Scenario: Default
- **WHEN** the app starts with no stored settings
- **THEN** `Show base layer ghost` is off

#### Scenario: Item enabled per mode
- **WHEN** the mode is Light Show, and then Full Layout
- **THEN** `Show base layer ghost` is enabled in Light Show and disabled in Full Layout

#### Scenario: Persisted
- **WHEN** the user turns `Show base layer ghost` on and restarts the app
- **THEN** it is still on

### Requirement: Lit key shows its legend
A key that is lit SHALL draw its full cap and legend, whatever the cap level, so a typed key and a key a ripple passes over print their characters on a hidden base layer as they normally do. A key is lit while it is held, while it fades after its release, and while a ripple pulse is on it. The cap SHALL be drawn at opacity `max(min(1, press / 0.55), pulseFraction)`, where `press` is the intensity of the key's press glow (0.55 or more while held) and `pulseFraction` is the strongest ripple pulse on the key as a fraction of its own peak (1 when the pulse starts, falling linearly to 0 over its 1.2 s). So the cap stays solid while held and fades out with the glow or the pulse. At rest it draws nothing and no timer runs.

#### Scenario: Typing on a hidden base layer
- **WHEN** the mode is Light Show, the base layer is shown with the cap level 0, and the key `A` is pressed
- **THEN** that key draws its cap, its legend and its glow

#### Scenario: Release
- **WHEN** the key is released
- **THEN** its cap and legend fade out together with its glow and are gone when the fade ends

#### Scenario: Ripple reaches a key
- **WHEN** the mode is Light Show on the base layer and a ripple pulse reaches a neighbour of a pressed key
- **THEN** the neighbour draws its cap and legend with the pulse, and they fade out as the pulse ends

#### Scenario: Cap opacity function
- **WHEN** the press intensity is 0, 0.55 and 1 with no pulse, and when the press intensity is 0 with a pulse fraction of 0.5
- **THEN** the cap opacity is 0, 1 and 1 in the first three cases and 0.5 in the last, and the larger of the two applies when both are present

### Requirement: Off-base layer ghost
In Light Show + Off-Base Layers, while the shown layer is not the base layer, the board SHALL show that layer's keys (cap level 1), and in every mode that shows caps a key SHALL be drawn as the key cap logic specifies: a key SHALL be tinted with the colour of its target layer when it is a layer key and with the shown layer's colour when it has its own assignment, and a key that falls through (`KC_TRNS`) SHALL stay uncoloured. The key cap logic MUST NOT change per mode.

#### Scenario: Held layer key
- **WHEN** the mode is Light Show + Off-Base Layers and `MO(1)` is held in live mode
- **THEN** layer 1's keys appear, the keys with their own layer 1 assignment tinted with layer 1's colour, and the `KC_TRNS` keys uncoloured

#### Scenario: Release
- **WHEN** the layer key is released
- **THEN** the ghost fades out and the board is empty again on the base layer

#### Scenario: Cached mode stepping
- **WHEN** the mode is Light Show + Off-Base Layers, no keys are live and the user steps to layer 2
- **THEN** layer 2 appears , and stepping back to layer 0 hides it

### Requirement: Layer fade
A change of the cap level SHALL animate over 0.25 s with an ease-in-out curve, and the animation MUST stop by itself when it ends. A change of mode or of a setting changes the level through the same path, so it starts at once and animates the same way. With the level unchanged no timer, animation or redraw MAY run.

#### Scenario: Fade duration
- **WHEN** the cap level changes from 0 to 1
- **THEN** the animation lasts 0.25 s

#### Scenario: Idle does nothing
- **WHEN** the cap level has not changed for a minute
- **THEN** no timer or animation runs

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
The cap level, the cap opacity of a pressed key and the overlay opacity SHALL be pure functions or values that `swift test` covers without a window or a clock: a table per mode of (shown layer, hotkey held, settings) to the cap level, and the opacity precedence of the Hover fade.

#### Scenario: Tables run headless
- **WHEN** `swift test` runs
- **THEN** it includes the per-mode cap-level tables, the layer-fade duration and the HUD placement persistence tests, with no window created
