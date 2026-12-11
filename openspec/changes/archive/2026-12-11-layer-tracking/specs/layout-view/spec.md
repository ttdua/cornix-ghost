## MODIFIED Requirements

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
