# keycode-legends Specification

## Purpose

Turns QMK v6 keycodes into short key legends, with the target layer of layer keys, for the layout view.

## Requirements

### Requirement: QMK v6 keycode legends
`KeycodeLegends` SHALL map a QMK v6 `UInt16` keycode, with the layout's custom keycodes, to a `Legend` made of a face (text or icon), an optional caption, an optional target layer with its layer operation, a transparency flag and a fallback flag, so that layer, tint and transparency are available as data to the view and to tests. The legend SHALL show what the key sends. It SHALL cover basic keys, modified keys (`LGUI(x)` and the other modifier wrappers), `MO/TG/TO/TT/OSL/DF/LT` layer keys, mod-tap, one-shot mods, `KC_TRNS`, `KC_NO`, media and system keys, `QK_MACRO_n`, and `QK_KB_n` mapped to `customKeycodes[n].shortName`. A keycode wrapped only in left or right Shift SHALL show the shifted character when the key has one (US layout). Unwrapped Shift, Ctrl, Alt, Cmd, Caps Lock, Backspace, Delete, Enter, Tab, Esc, Space, the arrows, Home, End, PgUp, PgDn, media keys, Eject and Print Screen SHALL use an icon face. Layer keys other than `LT` SHALL use a layer icon face and the layer operation, and the layer name SHALL be supplied as their caption by the resolver; `LT` SHALL show its tap key with the layer name as caption. Mod-tap SHALL show its tap key with the hold modifier symbols as caption; the face of a tap key follows the same rule as an unwrapped key, so `LT(1,KC_SPC)` shows the Space icon. Right-hand modifier keys SHALL keep the `R` distinction as a caption `R`. A one-shot with more than one modifier SHALL show the modifier text (`⇧⌃`). An unrecognised keycode MUST map to its hex form (for example `0x7F00`) flagged as fallback, which the view draws small and dimmed. The `MO(1)` text expectation of the former "Layer keys carry a target" scenario is replaced on purpose by the icon, operation and target expectation of the scenario of the same name.

#### Scenario: Basic and modified keys
- **WHEN** the keycodes for `Q`, `A` and `LGUI(C)` are mapped
- **THEN** the legends are `Q`, `A` and `⌘C`

#### Scenario: Shifted symbols
- **WHEN** `LSFT(KC_1)`, `LSFT(KC_2)`, `LSFT(KC_GRV)`, `LSFT(KC_BSLS)` and `RSFT(KC_MINS)` are mapped
- **THEN** the legends are `!`, `@`, `~`, `|` and `_`

#### Scenario: Shift with another modifier or without a shifted form
- **WHEN** `LSFT(LGUI(KC_4))` and `LSFT(KC_LEFT)` are mapped
- **THEN** the legends are `⇧⌘4` and `⇧←`

#### Scenario: Layer keys carry a target
- **WHEN** `0x5221` is mapped
- **THEN** the face is the momentary layer icon, the layer operation is `MO` and the target layer is 1

#### Scenario: Layer key shows the layer name
- **WHEN** a `MO(1)` key is resolved and layer 1 is named `Nav`
- **THEN** the caption is `Nav`, and with no name set it is `Layer 1`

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
- **THEN** its legend is the hex form of the keycode, flagged as fallback

#### Scenario: Tap and hold keys
- **WHEN** `LT(2,KC_A)`, mod-tap `LCTL_T(KC_A)` and one-shot `OSM(MOD_LSFT)` are mapped
- **THEN** `LT` shows `A` with target layer 2, mod-tap shows `A` with caption `⌃` and no target layer, and one-shot shift shows the Shift icon

#### Scenario: Wrapped icon keys and right-hand modifiers
- **WHEN** `LT(1,KC_SPC)`, `LCTL_T(KC_ESC)`, `KC_RSFT` and `OSM(MOD_LSFT|MOD_LCTL)` are mapped
- **THEN** the faces are the Space icon with target layer 1, the Esc icon with caption `⌃`, the Shift icon with caption `R`, and the text `⇧⌃`

#### Scenario: Icon keys
- **WHEN** Shift, Ctrl, Alt, Cmd, Caps Lock, Backspace, Delete, Enter, Tab, Esc, Space, the four arrows, Home, End, PgUp, PgDn, Eject and Print Screen are mapped
- **THEN** each has an icon face and no text

#### Scenario: Media and system keys
- **WHEN** play/pause, next, previous, volume up, volume down, mute, brightness up and brightness down are mapped
- **THEN** each has its own icon face

#### Scenario: Unknown keycode
- **WHEN** a keycode outside every known range is mapped
- **THEN** its legend is the hex form of the keycode (for example `0x7F00`), flagged as fallback, and nothing crashes

### Requirement: Fixture legends
Mapping the fixture keymap SHALL give the legends the user's keyboard shows, and every distinct keycode used by the fixture keymap SHALL have an entry in a checked-in golden list with its expected legend. No keycode of the fixture SHALL map to a hex fallback.

#### Scenario: Layer 0 positions
- **WHEN** layer 0 of the fixture is resolved
- **THEN** position `(0,1)` is `Q`, `(3,4)` is the momentary layer icon for layer 1, and `(1,1)` and `(1,2)` are `A` and `S`

#### Scenario: Custom key on layer 3
- **WHEN** layer 3 position `(3,2)` of the fixture is resolved
- **THEN** it is `0x7E00` and its legend is `BT0`

#### Scenario: Golden list covers the fixture
- **WHEN** the distinct keycodes of the fixture keymap are collected
- **THEN** each has a golden entry and maps to it, and no golden entry is unused

#### Scenario: Layer key tint
- **WHEN** a layer key is resolved
- **THEN** its tint layer equals its target layer, so the cap uses the colour of that layer in `LayerPalette`
