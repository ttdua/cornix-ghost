## MODIFIED Requirements

### Requirement: Layout drawing
When a layout is cached, the ghost SHALL draw one key per `KLEGeometry` key at its position and size, rotated keys drawn rotated, with the legend for the shown layer. Each key MUST be its own view so that a layer step redraws only keys whose content changed. Each key SHALL be drawn as a dark rounded cap with a subtle border and a crisp legend or icon; a flat tint rectangle MUST NOT be used.

#### Scenario: Fixture imported
- **WHEN** the fixture layout is cached and the ghost is shown
- **THEN** the ghost shows the 50 keys of the user's layout with layer 0 legends

#### Scenario: No cache
- **WHEN** no layout is cached
- **THEN** the ghost shows the placeholder canvas with the layer badge

#### Scenario: Cap style
- **WHEN** a key is idle on layer 0
- **THEN** it is drawn as a dark rounded cap with a thin border and its legend, with no tint fill

### Requirement: Transparent key fall-through
A key whose keycode is `KC_TRNS` on the shown layer SHALL show the legend resolved from the nearest lower layer that is not `KC_TRNS`, drawn dimmed and with no layer tint (the base look). The resolver SHALL return, per key, the legend, a `dimmed` flag, an optional tint layer index for a layer-switch key and an optional own-layer index for a key with its own assignment above layer 0, so these can be unit-tested without drawing. On layer 0 it SHALL show no legend.

#### Scenario: Falls through
- **WHEN** a position is `KC_TRNS` on layer 1 and `Q` on layer 0, and layer 1 is shown
- **THEN** it shows `Q`, dimmed, with no tint

#### Scenario: Multiple transparent layers
- **WHEN** a position is `KC_TRNS` on layers 2 and 1 and `A` on layer 0, and layer 2 is shown
- **THEN** it shows `A`, dimmed

#### Scenario: Own assignment tinted
- **WHEN** a position is `7` on layer 1 and layer 1 is shown
- **THEN** it shows `7` undimmed and its own-layer index is 1

### Requirement: Layer colors and names
Each layer SHALL have a color from a fixed ten-color palette indexed by layer number modulo ten. A layer-switch key SHALL be tinted with the color of its target layer, and on a layer above 0 a key with its own assignment SHALL be tinted with the shown layer's color; a transparent key MUST have no tint. Layers SHALL be named "Layer n" unless the user has set a name in Settings, and the name SHALL be stored in user defaults. A layer-switch key's target color takes precedence over the shown layer's color. With a cached layout, the layer pill in the centre gap SHALL show the layer name and a "LAYER n" label (n is the layer number); the placeholder canvas without a cache is unchanged.

#### Scenario: Layer key tint
- **WHEN** layer 0 is shown and `(3,4)` is `MO(1)`
- **THEN** that key is tinted with layer 1's color

#### Scenario: Custom name
- **WHEN** the user names layer 2 "Symbols"
- **THEN** the badge and HUD show "Symbols" while layer 2 is shown, and "Layer 3" for layer 3

#### Scenario: Layer key tint precedence
- **WHEN** layer 1 is shown and a position is `MO(2)` on layer 1
- **THEN** that key is tinted with layer 2's color, not layer 1's

#### Scenario: Layer pill label
- **WHEN** layer 1 is shown and a layout is cached
- **THEN** the pill in the centre gap shows the layer name and the label "LAYER 1"

#### Scenario: Pill without a cache
- **WHEN** no layout is cached
- **THEN** the placeholder canvas keeps the large layer name and no "LAYER n" label is added

## ADDED Requirements

### Requirement: Key effect settings
The app SHALL provide a Ripples setting (on by default) and a colour mode setting with the choices Layer Colours (default) and Rainbow, both in the Appearance menu and stored in user defaults. In Rainbow the glow hue SHALL be a static function of the key's horizontal position on the board; no timer SHALL run to change it. The glow of a held layer key MUST use its target layer's colour in both modes. In Layer Colours every other glow uses the shown layer's colour.

#### Scenario: Defaults
- **WHEN** the app runs with fresh defaults
- **THEN** Ripples is on and the colour mode is Layer Colours

#### Scenario: Setting persists
- **WHEN** the user turns Ripples off and restarts
- **THEN** Ripples is still off

#### Scenario: Rainbow hue is static
- **WHEN** the colour mode is Rainbow and a key is lit twice at different times
- **THEN** both lights use the same hue

#### Scenario: Rainbow follows position
- **WHEN** the colour mode is Rainbow and two keys at different horizontal positions are lit
- **THEN** their hues differ and the hue is `x / board width * 0.85`

#### Scenario: Held layer key in Rainbow
- **WHEN** the colour mode is Rainbow and a `MO(1)` key is held
- **THEN** its glow uses layer 1's colour
