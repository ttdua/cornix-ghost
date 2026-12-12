## ADDED Requirements

### Requirement: Legend legibility
Text on a key cap (face, fallback hex face and caption) SHALL never render below 6 pt, and a legend MUST NOT be clipped. Size and text SHALL come from a pure function of the text, the available width and the base size: the full text at the base size; else shrunk to no less than the larger of 6 pt and 70 % of the base size; else a short form under the same rule; else the full text at that smallest size, truncated with an ellipsis. The fitting MUST NOT add a timer, polling or animation.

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
