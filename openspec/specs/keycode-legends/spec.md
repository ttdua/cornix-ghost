# keycode-legends Specification

## Purpose

Turns QMK v6 keycodes into short key legends, with the target layer of layer keys, for the layout view.

## Requirements

### Requirement: QMK v6 keycode legends
`KeycodeLegends` SHALL map a QMK v6 `UInt16` keycode, with the layout's custom keycodes, to a short legend text and an optional target layer, so that layer, tint and transparency are available as data to the view and to tests. It SHALL cover basic keys, modified keys (`LGUI(x)` and the other modifier wrappers), `MO/TG/TO/TT/OSL/DF/LT` layer keys, mod-tap, one-shot mods, `KC_TRNS`, `KC_NO`, media and system keys, `QK_MACRO_n`, and `QK_KB_n` mapped to `customKeycodes[n].shortName`. An unrecognised keycode MUST map to its hex form (for example `0x7F00`).

#### Scenario: Basic and modified keys
- **WHEN** the keycodes for `Q`, `A` and `LGUI(C)` are mapped
- **THEN** the legends are `Q`, `A` and `⌘C`

#### Scenario: Layer keys carry a target
- **WHEN** `0x5221` is mapped
- **THEN** the legend is `MO(1)` and the target layer is 1

#### Scenario: Custom keycode
- **WHEN** `0x7E00` is mapped with the fixture's custom keycodes
- **THEN** the legend is `BT0`

#### Scenario: Multi-line short name
- **WHEN** `QK_KB_3` (short name `Next\nBT`) is mapped
- **THEN** the legend keeps both lines

#### Scenario: Transparent and none
- **WHEN** `KC_TRNS` and `KC_NO` are mapped
- **THEN** `KC_TRNS` is reported as transparent and `KC_NO` as an empty legend

#### Scenario: Custom keycode out of range
- **WHEN** `QK_KB_9` is mapped with 8 custom keycodes
- **THEN** its legend is the hex form of the keycode

#### Scenario: Tap and hold keys
- **WHEN** `LT(2,KC_A)`, mod-tap `LCTL_T(KC_A)` and one-shot `OSM(MOD_LSFT)` are mapped
- **THEN** `LT` shows the tap key with its target layer (`A`, target layer 2), mod-tap shows the tap key only (`A`, no target layer), and one-shot shift shows `⇧`

#### Scenario: Unknown keycode
- **WHEN** a keycode outside every known range is mapped
- **THEN** its legend is the hex form of the keycode (for example `0x7F00`) and nothing crashes

### Requirement: Fixture legends
Mapping the fixture keymap SHALL give the legends the user's keyboard shows.

#### Scenario: Layer 0 positions
- **WHEN** layer 0 of the fixture is resolved
- **THEN** position `(0,1)` is `Q`, `(3,4)` is `MO(1)`, and `(1,1)` and `(1,2)` are `A` and `S`

#### Scenario: Custom key on layer 3
- **WHEN** layer 3 position `(3,2)` of the fixture is resolved
- **THEN** it is `0x7E00` and its legend is `BT0`
