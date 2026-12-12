# layout-view Specification

## Purpose

How the ghost draws the cached layout: keys and legends for the shown layer, transparent-key fall-through, per-layer colors and names, and cached-mode layer stepping.

## Requirements

### Requirement: Layout drawing
When a layout is cached, the ghost SHALL draw one key per `KLEGeometry` key at its position and size, rotated keys drawn rotated, with the legend for the shown layer. Each key MUST be its own view so that a layer step redraws only keys whose content changed. Each key SHALL be drawn as a dark rounded cap with a subtle border and a crisp legend or icon; a flat tint rectangle MUST NOT be used. A destructive key keeps this cap but replaces the subtle border as the requirement "Destructive key outline" states.

#### Scenario: Fixture imported
- **WHEN** the fixture layout is cached and the ghost is shown
- **THEN** the ghost shows the 50 keys of the user's layout with layer 0 legends

#### Scenario: No cache
- **WHEN** no layout is cached
- **THEN** the ghost shows the placeholder canvas with the layer badge

#### Scenario: Cap style
- **WHEN** a key that is not destructive is idle on layer 0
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
Each layer SHALL have a color from a fixed ten-color palette indexed by layer number modulo ten. A layer-switch key SHALL be tinted with the color of its target layer, and on a layer above 0 a key with its own assignment SHALL be tinted with the shown layer's color; a transparent key MUST have no tint. Layers SHALL be named "Layer n" unless the user has set a name in Settings, and the name SHALL be stored in user defaults. With a cached layout, the centre gap between the halves MUST NOT show the layer name (only edit hints and the paused badge may appear there); the large name on the placeholder canvas and the HUD are unchanged. A layer-switch key's target color takes precedence over the shown layer's color.

#### Scenario: Layer key tint
- **WHEN** layer 0 is shown and `(3,4)` is `MO(1)`
- **THEN** that key is tinted with layer 1's color

#### Scenario: Custom name
- **WHEN** the user names layer 2 "Symbols"
- **THEN** the HUD and the captions of layer keys show "Symbols" for layer 2, and "Layer 3" for layer 3

#### Scenario: No layer name over the keys
- **WHEN** a layout is cached, the keys are shown and the ghost is not in edit mode
- **THEN** no layer name is drawn in the centre gap

#### Scenario: Layer key tint precedence
- **WHEN** layer 1 is shown and a position is `MO(2)` on layer 1
- **THEN** that key is tinted with layer 2's color, not layer 1's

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

### Requirement: Destructive key outline
The resolver SHALL carry the legend's `isDestructive` flag into the resolved key, and the flag MUST take part in the resolved key's equality so a layer step redraws a key whose flag changed. A destructive key SHALL be drawn with a static border of `KeyView.destructiveRed`, RGB (1.0, 0.12, 0.10), 2 pt wide, in place of the normal 1 pt border; that red MUST NOT equal any layer palette colour or profile colour. The border SHALL be drawn at full opacity whatever the key's `dimmed` state (the cap layer's display opacity still applies), SHALL NOT replace the key's fill, tint, face or caption, and MUST NOT use an animation, timer or extra layer.

#### Scenario: Flag reaches the resolved key
- **WHEN** a key holding `0x7C00` is resolved on layer 1
- **THEN** the resolved key has `isDestructive` true

#### Scenario: Flag survives fall-through
- **WHEN** a position is `KC_TRNS` on layer 1 and `0x7C03` on layer 0, and layer 1 is shown
- **THEN** the resolved key is dimmed and has `isDestructive` true

#### Scenario: Red border
- **WHEN** a destructive key and an ordinary key are drawn
- **THEN** the destructive key's border is `KeyView.destructiveRed` at 2 pt, and the ordinary key keeps its tint or white border at 1 pt

#### Scenario: Outline on a dimmed key
- **WHEN** a dimmed destructive key is drawn
- **THEN** its border is `KeyView.destructiveRed` at full opacity while its face stays dimmed

#### Scenario: Outline red is outside the palettes
- **WHEN** `KeyView.destructiveRed` is compared with every layer palette colour and profile colour
- **THEN** it equals none of them

#### Scenario: Flag takes part in equality
- **WHEN** two resolved keys differ only in `isDestructive`
- **THEN** they are not equal

### Requirement: Legend legibility
Text on a key cap (face, fallback hex face and caption) SHALL never render below 6 pt, and a legend MUST NOT be clipped. Size and text SHALL come from a pure function of the text, the available width and the base size: the full text at the base size; else shrunk to no less than the larger of 6 pt and 70 % of the base size; else a short form under the same rule; else the full text at that smallest size, truncated with an ellipsis. A legend MAY use at most 98 % of the available width (the rest absorbs the gap between the font measurement and the SwiftUI rendering). The fitting MUST NOT add a timer, polling or animation.

#### Scenario: Floor at small scale
- **WHEN** a text legend is fitted at scale 0.6
- **THEN** the computed size is at least 6 pt

#### Scenario: Fits unchanged
- **WHEN** a legend fits at the base size
- **THEN** the full text is shown at the base size

#### Scenario: Short form
- **WHEN** a legend with a short form does not fit even at the smallest size
- **THEN** the short form is shown

#### Scenario: Truncation
- **WHEN** a legend with no short form does not fit at the smallest size
- **THEN** it is shown at that size, truncated with an ellipsis

#### Scenario: Fallback hex face
- **WHEN** a fallback hex face is drawn at scale 0.6
- **THEN** its size is at least 6 pt

#### Scenario: Fixture legibility
- **WHEN** every key of every layer of the fixture is resolved and fitted at scales 0.6 and 1.0
- **THEN** every computed size is at least 6 pt

#### Scenario: Width margin
- **WHEN** a text legend is fitted to an available width `w`
- **THEN** a fit is accepted only when the measured width is at most `0.98 * w`, so the caption `Word` fits a 1u key at scale 0.6 at the 6 pt floor without truncation

#### Scenario: Icon-first fixture legibility
- **WHEN** every key of every layer of the fixture is resolved and fitted at scales 0.6 and 1.0
- **THEN** no legend is truncated at scale 1.0, and at scale 0.6 `Home`, `PgUp`, `PgDn` and the captions `Crop`, `Shot`, `Line`, `Word` and `Char` are not truncated; the set of legends still truncated at scale 0.6 (the multi-modifier legends the previous change measured, `⇧⌘4`, `⇧⌘5`, `⇧⌥←`, `⇧⌥→` and `⌃⌘␣`, now replaced by icons, so the set is recorded by the test) contains no legend of this change

#### Scenario: Code-drawn arrow icons
- **WHEN** a key whose face is the Bar, narrow-Block or wide-Block arrow icon is drawn
- **THEN** the view draws the icon from a code-defined `Shape` in white at the size of a standard key icon, with no SF Symbol, timer or animation

### Requirement: Per-line legend sizing
A multi-line legend SHALL size each line on its own, so only the longest line shrinks and shorter lines keep the base size.

#### Scenario: Per-line sizing
- **WHEN** a two-line legend has one long and one short line
- **THEN** the short line keeps the base size and only the long line is shrunk

### Requirement: Dimmed legend opacity
A dimmed key SHALL draw its face and caption at opacity 0.5 over the unchanged cap fill; an undimmed key draws them at full opacity.

#### Scenario: Dimmed opacity
- **WHEN** a dimmed key is drawn
- **THEN** its face and caption are at opacity 0.5 and an undimmed key's are at 1
