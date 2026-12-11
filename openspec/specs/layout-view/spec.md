# layout-view Specification

## Purpose

How the ghost draws the cached layout: keys and legends for the shown layer, transparent-key fall-through, per-layer colors and names, and cached-mode layer stepping.

## Requirements

### Requirement: Layout drawing
When a layout is cached, the ghost SHALL draw one key per `KLEGeometry` key at its position and size, rotated keys drawn rotated, with the legend for the shown layer. Each key MUST be its own view so that a layer step redraws only keys whose content changed.

#### Scenario: Fixture imported
- **WHEN** the fixture layout is cached and the ghost is shown
- **THEN** the ghost shows the 50 keys of the user's layout with layer 0 legends

#### Scenario: No cache
- **WHEN** no layout is cached
- **THEN** the ghost shows the placeholder canvas with the layer badge

### Requirement: Transparent key fall-through
A key whose keycode is `KC_TRNS` on the shown layer SHALL show the legend resolved from the nearest lower layer that is not `KC_TRNS`, drawn dimmed. The resolver SHALL return, per key, the legend, a `dimmed` flag and an optional tint layer index, so these can be unit-tested without drawing. On layer 0 it SHALL show no legend.

#### Scenario: Falls through
- **WHEN** a position is `KC_TRNS` on layer 1 and `Q` on layer 0, and layer 1 is shown
- **THEN** it shows `Q`, dimmed

#### Scenario: Multiple transparent layers
- **WHEN** a position is `KC_TRNS` on layers 2 and 1 and `A` on layer 0, and layer 2 is shown
- **THEN** it shows `A`, dimmed

### Requirement: Layer colors and names
Each layer SHALL have a color from a fixed ten-color palette indexed by layer number modulo ten. A layer-switch key SHALL be tinted with the color of its target layer. Layers SHALL be named "Layer n" unless the user has set a name in Settings, and the name SHALL be stored in user defaults.

#### Scenario: Layer key tint
- **WHEN** layer 0 is shown and `(3,4)` is `MO(1)`
- **THEN** that key is tinted with layer 1's color

#### Scenario: Custom name
- **WHEN** the user names layer 2 "Symbols"
- **THEN** the badge and HUD show "Symbols" while layer 2 is shown, and "Layer 3" for layer 3

### Requirement: Cached-mode layer stepping
The app SHALL provide next-layer, previous-layer and base-layer actions as global hotkeys (rebindable in Shortcuts) and as menu items; the base-layer action is labelled **Reset Layer**. Next and previous act only when not live. Next from the last layer MUST wrap to layer 0 and previous from layer 0 MUST wrap to the last layer; base sets layer 0. While live, next-layer and previous-layer MUST do nothing and only Reset Layer acts (see `layer-tracking`). Stepping with no cached layout MUST do nothing, and the shown layer MUST stay within the layout's layer count. Stepping SHALL redraw the ghost without adding any timer, polling or animation.

#### Scenario: Step through all layers
- **WHEN** the fixture is shown at layer 0 and next-layer runs ten times
- **THEN** the shown layer visits 1 through 9 and returns to 0

#### Scenario: Previous wraps
- **WHEN** layer 0 is shown and previous-layer runs
- **THEN** layer 9 is shown

#### Scenario: Base layer
- **WHEN** layer 5 is shown and base-layer runs
- **THEN** layer 0 is shown

#### Scenario: No layout
- **WHEN** no layout is cached and next-layer runs
- **THEN** nothing changes and the badge still reads "Layer 0"

#### Scenario: Idle budget
- **WHEN** the ghost shows the fixture layout and nothing changes
- **THEN** no timer or animation runs and the footprint stays under 30 MiB

#### Scenario: Stepping ignored while live
- **WHEN** live with layer 1 tracked and next-layer runs
- **THEN** layer 1 is still shown

#### Scenario: Reset Layer label
- **WHEN** the Shortcuts window lists the base-layer action
- **THEN** it reads "Reset layer" and the menu item reads "Reset Layer"

