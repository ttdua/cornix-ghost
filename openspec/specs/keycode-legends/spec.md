# keycode-legends Specification

## Purpose

Turns QMK v6 keycodes into short key legends, with the target layer of layer keys, for the layout view.

## Requirements

### Requirement: QMK v6 keycode legends
`KeycodeLegends` SHALL map a QMK v6 `UInt16` keycode, with the layout's custom keycodes, to a `Legend` made of a face (text or icon), an optional caption, an optional target layer with its layer operation, a transparency flag and a fallback flag, so that layer, tint and transparency are available as data to the view and to tests. The legend SHALL show what the key sends. It SHALL cover basic keys, modified keys (`LGUI(x)` and the other modifier wrappers), `MO/TG/TO/TT/OSL/DF/LT` layer keys, mod-tap, one-shot mods, `KC_TRNS`, `KC_NO`, media and system keys, `QK_MACRO_n`, and `QK_KB_n` mapped through `customKeycodes[n]`: a custom keycode whose `name` is in the Cornix table below SHALL show that table's legend, any other custom keycode SHALL show its `shortName` text as the firmware defines it (the four-character text limit applies to the app's own tables, not to firmware-defined names). A keycode wrapped only in left or right Shift SHALL show the shifted character when the key has one (US layout). Any other modified key SHALL show the wrapped key as its face, with the same face rule as an unwrapped key (its icon if it has one, such as arrows and Space, else text), and the modifier symbols as its caption, with the `R` marker kept for right-hand modifiers; a modified key SHALL NOT put the modifier symbols and the key in one text face. Unwrapped Shift, Ctrl, Alt, Cmd, Caps Lock, Backspace, Enter, Tab, Esc, Space, the arrows, media keys, Eject and Print Screen SHALL use an icon face. Delete, Home, End, PgUp and PgDn SHALL use the text face `Del`, `Home`, `End`, `PgUp` and `PgDn`, because their icons were not obvious. `KC_PWR` SHALL use a power icon face. Each mouse key (`KC_MS_*`, `KC_BTN1-8`, `KC_WH_*`, `KC_MS_ACCEL0-2`) SHALL use a mouse icon face with a caption: the button number `1`–`8`, an arrow `↑↓←→` for cursor and wheel keys, or `Acl0`–`Acl2`. The Cornix table, keyed by custom keycode `name` and not by index, SHALL be: `BT0`, `BT1`, `BT2` with a Bluetooth glyph face and a profile colour (green, red, blue); `NEXT_BT`, `PREV_BT`, `CLR_BT` with the glyph and caption `→`, `←`, `✕`; `SWITCH` with the text `USB` and `BLE` on two lines; `CLR_PEER` with the text `Peer` and caption `✕`. The profile colour is legend data separate from the face; the view SHALL use it as the tint of the key cap (fill and border), in place of the layer tint, so a profile key keeps its colour on every layer. A key without a profile colour keeps the layer tint. Layer keys other than `LT` SHALL carry the layer operation and the target layer. `TG`, `TO`, `DF`, `OSL` and `TT` SHALL use the text face `Tgl`, `To`, `Def`, `1x` and `Tap`, and the layer name SHALL be supplied as their caption by the resolver. `MO` SHALL use an empty text face and no caption, because the cap tint of its target layer is its whole legend; `LT` SHALL show its tap key with the layer name as caption. Mod-tap SHALL show its tap key with the hold modifier symbols as caption; the face of a tap key follows the same rule as an unwrapped key, so `LT(1,KC_SPC)` shows the Space icon. Right-hand modifier keys SHALL keep the `R` distinction as a caption `R`. A one-shot with more than one modifier SHALL show the modifier text (`⇧⌃`). An unrecognised keycode MUST map to its hex form (for example `0x7F00`) flagged as fallback, which the view draws small and dimmed. The text expectations of the former "Custom keycode" and "Multi-line short name" scenarios and the `Btn3`/`Power` text of the mouse and power keys are replaced on purpose by the icon expectations of the scenarios below. The `MO(1)` text expectation of the former "Layer keys carry a target" scenario is replaced on purpose by the empty-face, operation and target expectation of the scenario of the same name. The layer icon expectations, the "Layer key shows the layer name" expectation for `MO`, and the icon expectations for Delete, Home, End, PgUp and PgDn of the former scenarios are replaced on purpose by the text expectations of the scenarios below. The single-string expectations `⌘C`, `⇧⌘4` and `⇧←` of the former "Basic and modified keys" and "Shift with another modifier or without a shifted form" scenarios are replaced on purpose by the composed face-and-caption expectations of the scenarios below, and the "Shifted symbols" scenario now also states that its legends have no caption (the symbols themselves are unchanged). A wrapped mouse key shows the mouse icon with the modifier symbols as caption; its button or arrow caption is dropped on purpose, because the caption holds the modifiers. The other scenarios of this requirement are unchanged.

#### Scenario: Basic and modified keys
- **WHEN** the keycodes for `Q`, `A` and `LGUI(C)` are mapped
- **THEN** the legends are `Q`, `A`, and the text face `C` with caption `⌘`

#### Scenario: Shifted symbols
- **WHEN** `LSFT(KC_1)`, `LSFT(KC_2)`, `LSFT(KC_GRV)`, `LSFT(KC_BSLS)` and `RSFT(KC_MINS)` are mapped
- **THEN** the legends are `!`, `@`, `~`, `|` and `_`, each with no caption

#### Scenario: Shift with another modifier or without a shifted form
- **WHEN** `LSFT(LGUI(KC_4))` and `LSFT(KC_LEFT)` are mapped
- **THEN** the legends are the text face `4` with caption `⇧⌘`, and the left-arrow icon with caption `⇧`

#### Scenario: Composed legend for modifier-wrapped keys
- **WHEN** the 14 distinct modifier-wrapped codes of the fixture are mapped: `0x0804`, `0x082C`, `0x084F`, `0x0850`, `0x092C`, `0x0A21`, `0x0A22`, `0x044F`, `0x0450`, `0x024F`, `0x0250`, `0x064F`, `0x0650`, `0x0152`
- **THEN** each has the wrapped key as face (text `A`, `4` or `5`, or the Space, right-arrow, left-arrow or up-arrow icon) and the modifier symbols as caption (`⌘`, `⌃⌘`, `⇧⌘`, `⌥`, `⇧`, `⇧⌥` or `⌃`), and no face contains a modifier symbol

#### Scenario: Right-hand modifier marker in a composed legend
- **WHEN** `RCTL(KC_A)` and `LCTL(KC_A)` are mapped
- **THEN** the face is the text `A` in both, and the captions are `R⌃` and `⌃`

#### Scenario: Composed legends fit the cap
- **WHEN** each modified key of the fixture is drawn at scale 0.6 and at scale 1.0
- **THEN** the width of its text face (nominal size `0.26 * unit`) and of its caption (nominal size `0.15 * unit`) is at most the cap width minus padding (`0.82 * unit`), where `unit = round(34 * scale)`, so neither reaches the view's 0.5 minimum scale factor

#### Scenario: Wrapped power and mouse keys
- **WHEN** `LCTL(KC_SYSTEM_POWER)` (`0x01A5`) and `LCTL(KC_BTN1)` (`0x01D1`) are mapped
- **THEN** the faces are the power icon and the mouse icon, each with caption `⌃`, and the mouse button number is not shown

#### Scenario: Modified key with an unknown base key
- **WHEN** a modifier wrapper around a base key with no legend is mapped
- **THEN** its legend is the hex form of the keycode, flagged as fallback

#### Scenario: Layer keys carry a target
- **WHEN** `0x5221` is mapped
- **THEN** the face is empty text, the layer operation is `MO` and the target layer is 1

#### Scenario: Layer key shows the layer name
- **WHEN** a `TG(1)` key is resolved and layer 1 is named `Nav`
- **THEN** the caption is `Nav`, and with no name set it is `Layer 1`

#### Scenario: Momentary layer key has no caption
- **WHEN** a `MO(1)` key is resolved and layer 1 is named `Nav`
- **THEN** the face is empty and there is no caption, and the tint layer is 1

#### Scenario: Layer operations are text
- **WHEN** `TG(2)`, `TO(0)`, `DF(1)`, `OSL(3)` and `TT(3)` are mapped
- **THEN** the faces are the text `Tgl`, `To`, `Def`, `1x` and `Tap`, each with its layer operation and target layer

#### Scenario: Custom keycode
- **WHEN** `0x7E00`, `0x7E01` and `0x7E02` are mapped with the fixture's custom keycodes
- **THEN** each has the Bluetooth glyph face, no caption and the profile colour green, red and blue

#### Scenario: Other Cornix custom keycodes
- **WHEN** `NEXT_BT`, `PREV_BT`, `CLR_BT`, `SWITCH` and `CLR_PEER` are mapped
- **THEN** the legends are the glyph with caption `→`, the glyph with caption `←`, the glyph with caption `✕`, the two-line text `USB\nBLE`, and the text `Peer` with caption `✕`, and none has a profile colour

#### Scenario: Lookup by name
- **WHEN** a keycode named `BT1` is mapped at a different index than in the fixture
- **THEN** it still has the glyph and the red profile colour

#### Scenario: Multi-line short name
- **WHEN** a custom keycode named `FOO` with short name `Next\nBT` is mapped
- **THEN** its legend is the text `Next\nBT` with both lines kept, because a name outside the Cornix table keeps its `shortName` as the firmware defines it

#### Scenario: Profile colour replaces layer tint
- **WHEN** a `BT1` key is resolved on layer 0 and on layer 3
- **THEN** its profile colour is red in both cases and the cap tint is red, whatever the layer tint; a key without a profile colour keeps the layer tint

#### Scenario: Power and mouse keys
- **WHEN** `KC_PWR`, `KC_BTN3`, `KC_MS_UP`, `KC_WH_LEFT` and `KC_MS_ACCEL1` are mapped
- **THEN** the faces are the power icon, then the mouse icon four times, and the captions are no caption, `3`, `↑`, `←` and `Acl1`

#### Scenario: Mouse key captions
- **WHEN** `KC_BTN1` to `KC_BTN8`, `KC_MS_UP/DOWN/LEFT/RIGHT`, `KC_WH_UP/DOWN/LEFT/RIGHT` and `KC_MS_ACCEL0` to `KC_MS_ACCEL2` are mapped
- **THEN** the captions are `1` to `8`, `↑↓←→`, `↑↓←→` and `Acl0` to `Acl2`, in that order, each with the mouse icon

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
- **WHEN** Shift, Ctrl, Alt, Cmd, Caps Lock, Backspace, Enter, Tab, Esc, Space, the four arrows, Eject and Print Screen are mapped
- **THEN** each has an icon face and no text

#### Scenario: Navigation and delete keys are text
- **WHEN** Delete, Home, End, PgUp and PgDn are mapped
- **THEN** the faces are the text `Del`, `Home`, `End`, `PgUp` and `PgDn`, and none has an icon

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
- **THEN** position `(0,1)` is `Q`, `(3,4)` is the empty-face `MO` key for layer 1, with the layer 1 tint, and `(1,1)` and `(1,2)` are `A` and `S`

#### Scenario: Custom key on layer 3
- **WHEN** layer 3 position `(3,2)` of the fixture is resolved
- **THEN** it is `0x7E00` and its legend is the Bluetooth glyph with the green profile colour

#### Scenario: Golden list covers the fixture
- **WHEN** the distinct keycodes of the fixture keymap are collected
- **THEN** each has a golden entry and maps to it, and no golden entry is unused

#### Scenario: Layer key tint
- **WHEN** a layer key is resolved
- **THEN** its tint layer equals its target layer, so the cap uses the colour of that layer in `LayerPalette`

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

### Requirement: Table-driven special keycode legends
Legends for the QMK special keycodes in `0x7000-0x7FFF` that no other range of `KeycodeLegends` claims (this change adds no code outside that region) SHALL come from one data table whose rows map a keycode or a keycode range to a face and an optional caption, `Boot` (`0x7C00`) and `EEPR` (`0x7C03`) SHALL be rows of this table with the legends and destructive flag they already have. Macro (`0x7700-0x777F`) and custom (`0x7E00-0x7E3F`) keycodes SHALL keep their own resolvers, and a keycode with no row SHALL map to its hex form flagged as fallback. A checked-in fixture SHALL list the 310 keycodes Entropy can assign, as code and QMK name only, and a test SHALL fail when any of them resolves to the hex fallback, except the codes of a declared pending list in that test that names the ranges of the later changes; the test SHALL also fail when a code of the pending list already has a legend, so the list shrinks with each change. Each text line of a new legend SHALL be at most 4 characters.

#### Scenario: One row per code
- **WHEN** a keycode in the table is mapped
- **THEN** the legend is the row's face and caption, with `isFallback` false

#### Scenario: Code without a row
- **WHEN** `0x7F00` is mapped
- **THEN** its legend is the hex form `0x7F00` flagged as fallback

#### Scenario: Existing special codes unchanged
- **WHEN** `0x7C00` and `0x7C03` are mapped
- **THEN** the faces are `Boot` and `EEPR` and `isDestructive` is true, as before the table

#### Scenario: Macro and custom ranges not shadowed
- **WHEN** `0x7700` and a `QK_KB_n` code are mapped
- **THEN** the legends are `M0` and the legend of the first custom keycode (the Bluetooth glyph in the fixture), not a table row; `0x7E08` with the fixture's eight custom keycodes remains the hex fallback

#### Scenario: Entropy keycode coverage
- **WHEN** every code of the 310-code fixture is mapped
- **THEN** none is a fallback unless it is in the declared pending list, and the fixture holds exactly 310 distinct codes

#### Scenario: Special legends fit the cap
- **WHEN** each table legend is drawn at scale 0.6 and at scale 1.0
- **THEN** every text line of its face (nominal size `0.26 * unit`) and caption (`0.15 * unit`) has at most 4 characters and is at most `0.82 * unit` wide, with `unit = round(34 * scale)`

### Requirement: Magic keycode legends
The 35 QMK magic keycodes `0x7000-0x7022` SHALL have a legend made of a face and a state caption, in macOS wording and never as hex. Every text line SHALL be at most 4 characters and SHALL render without truncation at scale 0.6 and 1.0. The face SHALL be the modifier or key pair the setting acts on: `⌃⇪` (Ctrl-Caps, `0x7000-0x7002`), `Cap` (Caps Lock as Control, `0x7003-0x7004`), `L⌥⌘` (left Alt-GUI, `0x7005-0x7006`), `⌥⌘` (right Alt-GUI `0x7007-0x7008`, and both Alt-GUI `0x7014-0x7016`), `⌘` (GUI, `0x7009-0x700B`), `` `⎋ `` (grave-Esc, `0x700C-0x700D`), `\⌫` (backslash-backspace, `0x700E-0x7010`), `NKR` (NKRO, `0x7011-0x7013`), `L⌃⌘` (`0x7017-0x7018`), `R⌃⌘` (`0x7019-0x701A`), `⌃⌘` (Ctrl-GUI, `0x701B-0x701D`), `Hand` (EE_HANDS, `0x701E-0x701F`) and `⎋⇪` (Esc-Caps, `0x7020-0x7022`). The caption SHALL be `⇄`, `Undo` and `Tog` for swap, unswap and toggle, `On` and `Off` for the on and off codes (QMK order: `0x7003` off, `0x7004` on, `0x7009` GUI on, `0x700A` off, `0x7011` NKRO on, `0x7012` off), `L` and `R` for EE_HANDS left and right, and, for the right Alt-GUI pair, `R⇄` and `R↶` (swap and unswap), because `R⌥⌘` and `RUndo` do not fit at scale 0.6. Magic keys SHALL NOT be flagged destructive. The golden list of all 35 codes below is normative.

| Code | Face | Caption | Code | Face | Caption |
|---|---|---|---|---|---|
| `0x7000` | `⌃⇪` | `⇄` | `0x7012` | `NKR` | `Off` |
| `0x7001` | `⌃⇪` | `Undo` | `0x7013` | `NKR` | `Tog` |
| `0x7002` | `⌃⇪` | `Tog` | `0x7014` | `⌥⌘` | `⇄` |
| `0x7003` | `Cap` | `Off` | `0x7015` | `⌥⌘` | `Undo` |
| `0x7004` | `Cap` | `On` | `0x7016` | `⌥⌘` | `Tog` |
| `0x7005` | `L⌥⌘` | `⇄` | `0x7017` | `L⌃⌘` | `⇄` |
| `0x7006` | `L⌥⌘` | `Undo` | `0x7018` | `L⌃⌘` | `Undo` |
| `0x7007` | `⌥⌘` | `R⇄` | `0x7019` | `R⌃⌘` | `⇄` |
| `0x7008` | `⌥⌘` | `R↶` | `0x701A` | `R⌃⌘` | `Undo` |
| `0x7009` | `⌘` | `On` | `0x701B` | `⌃⌘` | `⇄` |
| `0x700A` | `⌘` | `Off` | `0x701C` | `⌃⌘` | `Undo` |
| `0x700B` | `⌘` | `Tog` | `0x701D` | `⌃⌘` | `Tog` |
| `0x700C` | ``⎋` | `⇄` | `0x701E` | `Hand` | `L` |
| `0x700D` | ``⎋` | `Undo` | `0x701F` | `Hand` | `R` |
| `0x700E` | `\⌫` | `⇄` | `0x7020` | `⎋⇪` | `⇄` |
| `0x700F` | `\⌫` | `Undo` | `0x7021` | `⎋⇪` | `Undo` |
| `0x7010` | `\⌫` | `Tog` | `0x7022` | `⎋⇪` | `Tog` |
| `0x7011` | `NKR` | `On` | | | |

#### Scenario: Swap, undo and toggle captions
- **WHEN** `0x7000`, `0x7001` and `0x7002` are mapped
- **THEN** the face is the text `⌃⇪` in all three and the captions are `⇄`, `Undo` and `Tog`

#### Scenario: On and off captions
- **WHEN** `0x7003`, `0x7004`, `0x7009`, `0x700A`, `0x7011` and `0x7012` are mapped
- **THEN** the faces are `Cap`, `Cap`, `⌘`, `⌘`, `NKR` and `NKR` and the captions are `Off`, `On`, `On`, `Off`, `On` and `Off`

#### Scenario: Left and right variants
- **WHEN** `0x7005`, `0x7006`, `0x7007`, `0x7017` and `0x7019` are mapped
- **THEN** the faces are `L⌥⌘`, `L⌥⌘`, `⌥⌘`, `L⌃⌘` and `R⌃⌘`, with captions `⇄`, `Undo`, `R⇄`, `⇄` and `⇄`

#### Scenario: EE_HANDS
- **WHEN** `0x701E` and `0x701F` are mapped
- **THEN** the face is `Hand` and the captions are `L` and `R`

#### Scenario: Every magic code has its legend
- **WHEN** each code from `0x7000` to `0x7022` is mapped
- **THEN** its face and caption equal the entry of a checked-in golden list of all 35 codes that follows the requirement text, and none is a fallback or has `isDestructive` set

#### Scenario: First code after the magic range
- **WHEN** `0x7023` is mapped
- **THEN** its legend is the hex form flagged as fallback
