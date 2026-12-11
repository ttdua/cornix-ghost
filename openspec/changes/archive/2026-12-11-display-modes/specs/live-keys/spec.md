## ADDED Requirements

### Requirement: Press effects in every display mode
The press glow, release fade and ripple SHALL draw in every display mode that shows the board, including when the key caps are hidden (Light Show, and Light Show + Off-Base Layers or Only Off the Base Layer on the base layer), and MUST NOT depend on the cap level. A key lit by a press or a ripple SHALL also draw its own cap and legend (see `display-modes`, "Lit key shows its legend").

#### Scenario: Light Show on the base layer
- **WHEN** the mode is Light Show and a key is pressed
- **THEN** that key's glow draws, its cap and legend draw with it, and ripples reach its neighbours

#### Scenario: Idle in Light Show
- **WHEN** the mode is Light Show and no key is held, fading or rippling
- **THEN** nothing draws and no timer or redraw is scheduled

#### Scenario: Legend with the cap hidden
- **WHEN** the mode is Light Show on the base layer and a key is pressed
- **THEN** that key draws its cap and legend as the `display-modes` requirement "Lit key shows its legend" says, as well as its glow
