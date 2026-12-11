## MODIFIED Requirements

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

## ADDED Requirements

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
