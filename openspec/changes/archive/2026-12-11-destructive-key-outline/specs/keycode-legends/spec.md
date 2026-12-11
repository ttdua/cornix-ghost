## ADDED Requirements

### Requirement: Destructive key flag
`Legend` SHALL carry an `isDestructive` flag, false by default, that marks a key whose effect is irreversible or disruptive. `KeycodeLegends` SHALL set it for QMK `QK_BOOT` (`0x7C00`) and `QK_CLEAR_EEPROM` (`0x7C03`), matched by code, and for the Cornix custom keycodes named `CLR_BT` and `CLR_PEER`, matched by `name` and not by index. `0x7C00` SHALL map to the text face `Boot` and `0x7C03` to the text face `EEPR`, neither flagged as fallback. No other keycode SHALL set the flag, and the flag SHALL NOT change a legend's face, caption or profile colour.

#### Scenario: QMK destructive codes
- **WHEN** `0x7C00` and `0x7C03` are mapped
- **THEN** the faces are the text `Boot` and `EEPR`, `isDestructive` is true and `isFallback` is false

#### Scenario: Cornix destructive keys
- **WHEN** `CLR_BT` and `CLR_PEER` are mapped
- **THEN** each has `isDestructive` true and keeps its glyph with caption `✕`, and the text `Peer` with caption `✕`, as before

#### Scenario: Destructive lookup by name
- **WHEN** a keycode named `CLR_PEER` is mapped at a different index than in the fixture
- **THEN** it still has `isDestructive` true

#### Scenario: Other keys are not flagged
- **WHEN** `Q`, `BT1`, `NEXT_BT`, `SWITCH`, `0x7C01` and a custom keycode named `FOO` are mapped
- **THEN** `isDestructive` is false for each

#### Scenario: CLR_BT lookup by name
- **WHEN** a keycode named `CLR_BT` is mapped at a different index than in the fixture
- **THEN** it still has `isDestructive` true
