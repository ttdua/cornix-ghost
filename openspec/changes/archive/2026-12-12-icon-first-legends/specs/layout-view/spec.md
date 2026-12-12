## MODIFIED Requirements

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
