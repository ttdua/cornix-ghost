# keycode-legends Specification

## Purpose

Turns QMK v6 keycodes into short key legends, with the target layer of layer keys, for the layout view.

## Requirements

### Requirement: QMK v6 keycode legends
`KeycodeLegends` SHALL map a QMK v6 `UInt16` keycode, with the layout's custom keycodes, to a `Legend` made of a face (text or icon), an optional caption, an optional target layer with its layer operation, a transparency flag and a fallback flag, so that layer, tint and transparency are available as data to the view and to tests. The legend SHALL show what the key sends. It SHALL cover basic keys, modified keys (`LGUI(x)` and the other modifier wrappers), `MO/TG/TO/TT/OSL/DF/LT` layer keys, mod-tap, one-shot mods, `KC_TRNS`, `KC_NO`, media and system keys, `QK_MACRO_n`, and `QK_KB_n` mapped through `customKeycodes[n]`: a custom keycode whose `name` is in the Cornix table below SHALL show that table's legend, any other custom keycode SHALL show its `shortName` text as the firmware defines it (the four-character text limit applies to the app's own tables, not to firmware-defined names). A keycode wrapped only in left or right Shift SHALL show the shifted character when the key has one (US layout). Any other modified key SHALL show the wrapped key as its face, with the same face rule as an unwrapped key (its icon if it has one, such as arrows and Space, else text), and the modifier symbols as its caption, with the `R` marker kept for right-hand modifiers; a modified key SHALL NOT put the modifier symbols and the key in one text face. Unwrapped Shift, Ctrl, Alt, Cmd, Caps Lock, Backspace, Enter, Tab, Esc, Space, the arrows, media keys, Eject and Print Screen SHALL use an icon face. Delete and End SHALL use the text face `Del` and `End`. Home SHALL use a house icon face with no text, and PgUp and PgDn SHALL use the two-line text face `Pg\nUp` and `Pg\nDn`, because `Home`, `PgUp` and `PgDn` as one line do not fit a 1u key at scale 0.6. `KC_PWR` SHALL use a power icon face. Each mouse key (`KC_MS_*`, `KC_BTN1-8`, `KC_WH_*`, `KC_MS_ACCEL0-2`) SHALL use a mouse icon face with a caption: the button number `1`–`8`, an arrow `↑↓←→` for cursor and wheel keys, or `Acl0`–`Acl2`. The Cornix table, keyed by custom keycode `name` and not by index, SHALL be: `BT0`, `BT1`, `BT2` with a Bluetooth glyph face and a profile colour (green, red, blue); `NEXT_BT`, `PREV_BT`, `CLR_BT` with the glyph and caption `→`, `←`, `✕`; `SWITCH` with the text `USB` and `BLE` on two lines; `CLR_PEER` with the text `Peer` and caption `✕`. The profile colour is legend data separate from the face; the view SHALL use it as the tint of the key cap (fill and border), in place of the layer tint, so a profile key keeps its colour on every layer. A key without a profile colour keeps the layer tint. Layer keys other than `LT` SHALL carry the layer operation and the target layer. `TG`, `TO`, `DF`, `OSL` and `TT` SHALL use the text face `Tgl`, `To`, `Def`, `1x` and `Tap`, and the layer name SHALL be supplied as their caption by the resolver. `MO` SHALL use an empty text face and no caption, because the cap tint of its target layer is its whole legend; `LT` SHALL show its tap key with the layer name as caption. Mod-tap SHALL show its tap key with the hold modifier symbols as caption; the face of a tap key follows the same rule as an unwrapped key, so `LT(1,KC_SPC)` shows the Space icon. Right-hand modifier keys SHALL keep the `R` distinction as a caption `R`. A one-shot with more than one modifier SHALL show the modifier text (`⇧⌃`). An unrecognised keycode MUST map to its hex form (for example `0x7F00`) flagged as fallback, which the view draws small and dimmed. The text expectations of the former "Custom keycode" and "Multi-line short name" scenarios and the `Btn3`/`Power` text of the mouse and power keys are replaced on purpose by the icon expectations of the scenarios below. The `MO(1)` text expectation of the former "Layer keys carry a target" scenario is replaced on purpose by the empty-face, operation and target expectation of the scenario of the same name. The layer icon expectations, the "Layer key shows the layer name" expectation for `MO`, and the icon expectations for Delete, Home, End, PgUp and PgDn of the former scenarios are replaced on purpose by the text expectations of the scenarios below. The single-string expectations `⌘C`, `⇧⌘4` and `⇧←` of the former "Basic and modified keys" and "Shift with another modifier or without a shifted form" scenarios are replaced on purpose by the composed face-and-caption expectations of the scenarios below, and the "Shifted symbols" scenario now also states that its legends have no caption (the symbols themselves are unchanged). A wrapped mouse key shows the mouse icon with the modifier symbols as caption; its button or arrow caption is dropped on purpose, because the caption holds the modifiers. The scenarios "Composed legend for modifier-wrapped keys", "Shift with another modifier or without a shifted form", "Composed legends fit the cap" and "Navigation and delete keys are text" of this requirement are replaced on purpose by the scenarios of the same or similar name below, and the `M0` text expectation of the table requirement is replaced on purpose by the macro-icon expectation. Icon-first chord legends: a modified key SHALL follow the priority order familiar icon, else familiar text, else an icon with a small caption, and the shortcut icons assume the macOS default shortcuts. The system chords of the table below SHALL have their own legend, keyed by the exact keycode, in place of the wrapped key's face with modifier symbols as caption: `LGUI(KC_SPC)` the magnifying-glass icon with no caption; `LCTL(LGUI(KC_SPC))` the smiley icon with no caption; `KC_F11` (basic key, not wrapped) the desktop icon with no caption; `LCTL(KC_UP)` the Mission Control icon (`rectangle.3.group`) with no caption; `LSFT(LGUI(KC_4))` the viewfinder icon with caption `Crop`; `LSFT(LGUI(KC_5))` the camera-viewfinder icon with caption `Shot`. Navigation chords on `KC_LEFT` and `KC_RIGHT` SHALL follow a rule that depends on the modifier set and ignores the right-hand bit, so `RALT`, `RSFT` and `RGUI` give the same legend as the left-hand modifier and no `R` marker: Cmd alone shows a line-arrow icon (arrow to a bar, pointing left or right) with caption `Line`; Alt alone shows the arrow with a **Bar** (a plain cursor move) with caption `Word`; Shift alone shows the arrow with a narrow **Block** (a selection) with caption `Char`; Shift with Alt shows the arrow with a wide **Block** with caption `Word`. The Bar and Block arrows SHALL be drawn in code, not SF Symbols. Any other modifier combination on an arrow (for example `LCTL(KC_LEFT)` with caption `⌃`, or `RCTL(KC_LEFT)` with caption `R⌃`), and every other modified key (for example `LGUI(KC_A)`), SHALL keep the wrapped key's face with the modifier symbols as caption, with the `R` marker kept for right-hand modifiers. A macro key `QK_MACRO_n` (`0x7700-0x777F`) SHALL show a generic macro icon with the macro index `n` as caption, because the app reads the keymap but not the macro contents.

#### Scenario: Basic and modified keys
- **WHEN** the keycodes for `Q`, `A` and `LGUI(C)` are mapped
- **THEN** the legends are `Q`, `A`, and the text face `C` with caption `⌘`

#### Scenario: Shifted symbols
- **WHEN** `LSFT(KC_1)`, `LSFT(KC_2)`, `LSFT(KC_GRV)`, `LSFT(KC_BSLS)` and `RSFT(KC_MINS)` are mapped
- **THEN** the legends are `!`, `@`, `~`, `|` and `_`, each with no caption

#### Scenario: Shift with another modifier or without a shifted form
- **WHEN** `LSFT(LGUI(KC_4))`, `LSFT(KC_LEFT)` and `LCTL(LSFT(KC_A))` are mapped
- **THEN** the legends are the viewfinder icon with caption `Crop`, the left-arrow-with-narrow-Block icon with caption `Char`, and the text face `A` with caption `⇧⌃`

#### Scenario: Composed legend for modifier-wrapped keys
- **WHEN** `LGUI(KC_A)` (`0x0804`), `LCTL(KC_A)` and `LALT(KC_Q)` are mapped
- **THEN** each has the wrapped key as text face (`A`, `A`, `Q`) and the modifier symbols as caption (`⌘`, `⌃`, `⌥`), and no face contains a modifier symbol

#### Scenario: Fixture chords have an icon-first legend
- **WHEN** the 13 other distinct modifier-wrapped codes of the fixture are mapped: `0x082C`, `0x084F`, `0x0850`, `0x092C`, `0x0A21`, `0x0A22`, `0x044F`, `0x0450`, `0x024F`, `0x0250`, `0x064F`, `0x0650`, `0x0152`
- **THEN** none has a text face and none has modifier symbols as caption: `0x082C` is the magnifying-glass icon, `0x092C` the smiley icon, `0x0152` the Mission Control icon (each with no caption), `0x0A21` the viewfinder icon with `Crop`, `0x0A22` the camera-viewfinder icon with `Shot`, `0x084F` and `0x0850` the line-arrow icons (right, left) with `Line`, `0x044F` and `0x0450` the arrow-with-Bar icons with `Word`, `0x024F` and `0x0250` the arrow-with-narrow-Block icons with `Char`, `0x064F` and `0x0650` the arrow-with-wide-Block icons with `Word`

#### Scenario: Navigation chord rule ignores the right-hand bit
- **WHEN** `LALT(KC_LEFT)`, `RALT(KC_LEFT)`, `LSFT(KC_RIGHT)`, `RSFT(KC_RIGHT)`, `LGUI(KC_LEFT)`, `RGUI(KC_LEFT)` and `LSFT(LALT(KC_RIGHT))` with the right-hand bit set are mapped
- **THEN** each right-hand legend equals its left-hand legend, none has an `R` caption, and the captions are `Word`, `Word`, `Char`, `Char`, `Line`, `Line` and `Word`

#### Scenario: F11 and the system chord table
- **WHEN** `KC_F11`, `LGUI(KC_SPC)`, `LCTL(LGUI(KC_SPC))`, `LCTL(KC_UP)`, `LSFT(LGUI(KC_4))` and `LSFT(LGUI(KC_5))` are mapped
- **THEN** the faces are the desktop, magnifying-glass, smiley and Mission Control icons with no caption, then the viewfinder icon with `Crop` and the camera-viewfinder icon with `Shot`

#### Scenario: Bar and Block arrows are code-drawn
- **WHEN** the Bar, narrow-Block and wide-Block arrow icons are looked up as SF Symbols
- **THEN** none has a symbol name and each is drawn by the view in code

#### Scenario: Home and paging keys
- **WHEN** `KC_HOME`, `KC_PGUP` and `KC_PGDN` are mapped
- **THEN** the faces are the house icon with no text, the text `Pg\nUp` and the text `Pg\nDn`

#### Scenario: Right-hand modifier marker in a composed legend
- **WHEN** `RCTL(KC_A)` and `LCTL(KC_A)` are mapped
- **THEN** the face is the text `A` in both, and the captions are `R⌃` and `⌃`

#### Scenario: Composed legends fit the cap
- **WHEN** each modified key of the fixture is drawn at scale 0.6 and at scale 1.0
- **THEN** the width of its text face (nominal size `0.26 * unit`) and of its caption (nominal size `0.15 * unit`) is at most the cap width minus padding (`0.82 * unit`), where `unit = round(34 * scale)`, so neither reaches the view's 0.5 minimum scale factor; in addition, every caption of an icon-first chord (`Crop`, `Shot`, `Line`, `Word`, `Char`) and every line of the faces `Pg`/`Up` and `Pg`/`Dn`, fitted by `LegendFit` at its nominal size raised to the 6 pt floor, has a size of at least 6 pt and is not truncated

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
- **WHEN** Delete and End are mapped
- **THEN** the faces are the text `Del` and `End`, and neither has an icon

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
Legends for the QMK special keycodes in `0x7000-0x7FFF`, and for the dynamic `TD`, `PDF` and `LM` ranges `LM` `0x5000-0x51FF`, `PDF` `0x52E0-0x52FF` and `TD` `0x5700-0x57FF`, that no other range of `KeycodeLegends` claims SHALL come from one data table whose rows map a keycode or a keycode range to a face and an optional caption, `Boot` (`0x7C00`) and `EEPR` (`0x7C03`) SHALL be rows of this table with the legends and destructive flag they already have. Macro (`0x7700-0x777F`, generic macro icon with the index as caption) and custom (`0x7E00-0x7E3F`) keycodes SHALL keep their own resolvers, and a keycode with no row SHALL map to its hex form flagged as fallback. A checked-in fixture SHALL list the 310 keycodes Entropy can assign, as code and QMK name only, and a test SHALL fail when any of them resolves to the hex fallback, except the codes of a declared pending list in that test that names the ranges of the later changes; the test SHALL also fail when a code of the pending list already has a legend, so the list shrinks with each change. Each text line of a new legend SHALL be at most 4 characters; the one exception is the modifier caption of an `LM` key, which has no fixed length and SHALL fit the cap width. This change widens the gate of the table from `0x7000-0x7FFF` to `0x5000-0x7FFF`; the resolvers for basic keys, modifier wrappers, mod-tap, layer-tap, layer keys (`0x5200-0x52DF`, which keeps the one-shot mods `0x52A0-0x52BF`), macro and custom keycodes SHALL still run first, and any code of the gate without a row (for example `0x5300-0x56FF` and `0x5800-0x6FFF`) stays the hex fallback. The pending list of the coverage test SHALL be empty once this change and the lighting legends are both in, so no code of the 310-code fixture resolves to hex; the 310-code count is unchanged.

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
- **THEN** the legends are the macro icon with caption `0` and the legend of the first custom keycode (the Bluetooth glyph in the fixture), not a table row; `0x7E08` with the fixture's eight custom keycodes remains the hex fallback

#### Scenario: Entropy keycode coverage
- **WHEN** every code of the 310-code fixture is mapped
- **THEN** none is a fallback unless it is in the declared pending list, which is empty, and the fixture holds exactly 310 distinct codes

#### Scenario: Special legends fit the cap
- **WHEN** each table legend is drawn at scale 0.6 and at scale 1.0
- **THEN** every text line of its face (nominal size `0.26 * unit`) and caption (`0.15 * unit`) has at most 4 characters (an `LM` caption is checked for width only) and is at most `0.82 * unit` wide, with `unit = round(34 * scale)`

#### Scenario: Gate widened without shadowing
- **WHEN** `0x5700`, `0x52E0`, `0x5000`, `0x5300` and `0x5800` are mapped, and `0x5221` (`MO(1)`) and `0x52A2` (one-shot Shift) are mapped
- **THEN** the first three have table legends, `0x5300` and `0x5800` are the hex fallback, and `0x5221` and `0x52A2` keep their layer-key legends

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

### Requirement: Lighting keycode legends
The 40 QMK lighting keycodes `0x7800-0x7806` (backlight), `0x7820-0x7833` (underglow and its presets) and `0x7840-0x784C` (RGB Matrix) SHALL have a legend whose face names the light and whose caption names the action, never as hex. The face SHALL be `BL` for backlight, `RGB` for underglow and its presets, and `RM` for RGB Matrix. The caption SHALL be `On`, `Off` and `Tog` for on, off and toggle; `-` and `+` for backlight brightness down and up; `Step` for `BL_STEP` and `Brth` for `BL_BRTG`; `Next` and `Prev` for the next and previous mode (`RGB_MOD`, `RGB_RMOD`, `RM_NEXT`, `RM_PREV`); `H+`, `H-`, `S+`, `S-`, `V+`, `V-` for hue, saturation and value up and down; `Sp+` and `Sp-` for speed up and down; and, for the presets `RGB_M_P` to `RGB_M_T`, the preset name `Pln`, `Brth`, `Rain`, `Swrl`, `Snak`, `Knit`, `Xms`, `Grad`, `Test`. Every text line SHALL be at most 4 characters and the view SHALL draw each face line and caption of these legends whole, without truncation and without a short form, at scale 0.6 and 1.0. Lighting keys SHALL NOT be flagged destructive. Codes between the families (`0x7807-0x781F`, `0x7834-0x783F`) and `0x784D-0x7BFF` SHALL keep the hex fallback. The golden list of all 40 codes below is normative.

| Code | Face | Caption | Code | Face | Caption |
|---|---|---|---|---|---|
| `0x7800` | `BL` | `On` | `0x782E` | `RGB` | `Swrl` |
| `0x7801` | `BL` | `Off` | `0x782F` | `RGB` | `Snak` |
| `0x7802` | `BL` | `Tog` | `0x7830` | `RGB` | `Knit` |
| `0x7803` | `BL` | `-` | `0x7831` | `RGB` | `Xms` |
| `0x7804` | `BL` | `+` | `0x7832` | `RGB` | `Grad` |
| `0x7805` | `BL` | `Step` | `0x7833` | `RGB` | `Test` |
| `0x7806` | `BL` | `Brth` | `0x7840` | `RM` | `On` |
| `0x7820` | `RGB` | `Tog` | `0x7841` | `RM` | `Off` |
| `0x7821` | `RGB` | `Next` | `0x7842` | `RM` | `Tog` |
| `0x7822` | `RGB` | `Prev` | `0x7843` | `RM` | `Next` |
| `0x7823` | `RGB` | `H+` | `0x7844` | `RM` | `Prev` |
| `0x7824` | `RGB` | `H-` | `0x7845` | `RM` | `H+` |
| `0x7825` | `RGB` | `S+` | `0x7846` | `RM` | `H-` |
| `0x7826` | `RGB` | `S-` | `0x7847` | `RM` | `S+` |
| `0x7827` | `RGB` | `V+` | `0x7848` | `RM` | `S-` |
| `0x7828` | `RGB` | `V-` | `0x7849` | `RM` | `V+` |
| `0x7829` | `RGB` | `Sp+` | `0x784A` | `RM` | `V-` |
| `0x782A` | `RGB` | `Sp-` | `0x784B` | `RM` | `Sp+` |
| `0x782B` | `RGB` | `Pln` | `0x784C` | `RM` | `Sp-` |
| `0x782C` | `RGB` | `Brth` | | | |
| `0x782D` | `RGB` | `Rain` | | | |

#### Scenario: Backlight legends
- **WHEN** `0x7800` to `0x7806` are mapped
- **THEN** the face is `BL` and the captions are `On`, `Off`, `Tog`, `-`, `+`, `Step` and `Brth`

#### Scenario: Underglow controls
- **WHEN** `0x7820`, `0x7821`, `0x7822`, `0x7829` and `0x782A` are mapped
- **THEN** the face is `RGB` and the captions are `Tog`, `Next`, `Prev`, `Sp+` and `Sp-`

#### Scenario: Underglow presets
- **WHEN** `0x782B` to `0x7833` are mapped
- **THEN** the face is `RGB` and the captions are `Pln`, `Brth`, `Rain`, `Swrl`, `Snak`, `Knit`, `Xms`, `Grad` and `Test`

#### Scenario: RGB Matrix legends
- **WHEN** `0x7840`, `0x7843`, `0x7845` and `0x784C` are mapped
- **THEN** the face is `RM` and the captions are `On`, `Next`, `H+` and `Sp-`

#### Scenario: Every lighting code has its legend
- **WHEN** each of the 40 lighting codes is mapped
- **THEN** its face and caption equal the entry of a checked-in golden list of all 40 codes that follows the requirement text, and none is a fallback or has `isDestructive` set

#### Scenario: Codes between the families
- **WHEN** `0x7807`, `0x781F`, `0x7834`, `0x783F` and `0x784D` are mapped
- **THEN** each legend is its hex form flagged as fallback

#### Scenario: Lighting legends drawn whole
- **WHEN** each lighting legend is fitted to a 1u key at scale 0.6 and at scale 1.0 the way the view fits it (`KeyView.legendFits`, `unit = round(34 * scale)`)
- **THEN** every face line and the caption have at most 4 characters, are not truncated, and keep their own text rather than a short form

#### Scenario: Lighting codes leave the pending list
- **WHEN** the Entropy coverage test runs
- **THEN** no lighting code is in its pending list and none of the 40 resolves to the hex fallback

### Requirement: Special and dynamic keycode legends
The 22 QMK special keycodes `0x7C02`, `0x7C14-0x7C16`, `0x7C18-0x7C1E`, `0x7C52-0x7C57`, `0x7C59` and `0x7C73`, `0x7C79-0x7C7B`, and the dynamic families `TD(n)`, `PDF(n)` and `LM(layer,mods)`, SHALL have a legend and SHALL NOT map to hex. A legend SHALL be an icon face that stands for the function with a small text caption that names it, except the space-cadet keys, whose face is the bracket the key types. The legends SHALL be, as face then caption: `0x7C02` `DB_TOGG` a bug icon, `Dbg`; `0x7C14` `QK_MAKE` a hammer icon, `Make`; `0x7C15` `KC_ASTG` a text-size icon, `Auto`; `0x7C16` `KC_GESC` the Esc icon, `` ` ``; `0x7C18`, `0x7C1A`, `0x7C1C` (`KC_LCPO`, `KC_LSPO`, `KC_LAPO`) the text `(` with caption `⌃`, `⇧`, `⌥`; `0x7C19`, `0x7C1B`, `0x7C1D` (`KC_RCPC`, `KC_RSPC`, `KC_RAPC`) the text `)` with caption `R⌃`, `R⇧`, `R⌥`; `0x7C1E` `KC_SFTENT` the Enter icon, `R⇧`; `0x7C52` `CMB_TOG` an overlapping-squares icon, `Cmb`; `0x7C53` and `0x7C54` a record icon, `1` and `2`; `0x7C55` a stop icon, `Stop`; `0x7C56` and `0x7C57` a play icon, `1` and `2`; `0x7C59` `QK_LOCK` a filled-lock icon, `Key`; `0x7C73` a text icon, `Cap`; `0x7C79` and `0x7C7A` a repeat icon, `Rpt` and `Alt`; `0x7C7B` an open-lock icon, `Lyr`. `TD(n)` (`0x5700-0x57FF`, n = `code - 0x5700`) SHALL show a tap icon with the caption `TD` followed by n for n below 10, and the bare number for n of 10 and above (`TDn` truncates at scale 0.6 from two digits). `PDF(n)` (`0x52E0-0x52FF`, n = `code - 0x52E0`) SHALL show a pin icon, layer operation `df` and target layer n, so the layer resolver supplies the layer name as caption. `LM(layer,mods)` (`0x5000-0x51FF`, layer = `(code - 0x5000) >> 5`, mods = the low 5 bits, as `KeycodeTables.modifiers` reads them) SHALL show a layered icon, the modifier symbols as caption, the new layer operation `lm` and the target layer; the layer resolver SHALL keep the modifier caption of an `lm` key instead of the layer name, and the cap takes the layer tint. An `LM` key with no modifier bit (mods `0`) SHALL show the layered icon with no caption. Text lines of the new legends SHALL be at most 4 characters (an `LM` caption is checked for width only), SHALL fit the cap at scale 0.6 and 1.0 without truncation (`Make` is borderline at scale 0.6, flagged by the `LegendFit` measurement and whole in the rendered image; an `LM` caption of three or more modifier glyphs is the accepted exception: it truncates at scale 0.6, and `R⇧⌃⌥⌘` also at scale 1.0, like the existing multi-modifier legends), and none of these keys SHALL be flagged destructive. The one-shot mods `0x52A1-0x52BF` SHALL keep their existing legends and `0x52A0` SHALL stay the hex fallback.

#### Scenario: Debug, build and toggle keys
- **WHEN** `0x7C02`, `0x7C14`, `0x7C15`, `0x7C16`, `0x7C52` and `0x7C59` are mapped
- **THEN** the faces are the bug, hammer, text-size, Esc, overlapping-squares and filled-lock icons with captions `Dbg`, `Make`, `Auto`, `` ` ``, `Cmb` and `Key`, none a fallback and none destructive

#### Scenario: Space-cadet keys
- **WHEN** `0x7C18` to `0x7C1D` and `0x7C1E` are mapped
- **THEN** the faces are the text `(`, `)`, `(`, `)`, `(`, `)` with captions `⌃`, `R⌃`, `⇧`, `R⇧`, `⌥`, `R⌥`, and `0x7C1E` is the Enter icon with caption `R⇧`

#### Scenario: Dynamic macro keys
- **WHEN** `0x7C53` to `0x7C57` are mapped
- **THEN** the faces are the record icon twice, the stop icon and the play icon twice, with captions `1`, `2`, `Stop`, `1`, `2`

#### Scenario: Caps Word, repeat and layer lock
- **WHEN** `0x7C73`, `0x7C79`, `0x7C7A` and `0x7C7B` are mapped
- **THEN** the faces are the text icon, the repeat icon twice and the open-lock icon, with captions `Cap`, `Rpt`, `Alt` and `Lyr`

#### Scenario: Tap dance slots
- **WHEN** `0x5700`, `0x5763` and `0x5764` are mapped
- **THEN** the face is the tap icon and the captions are `TD0`, `99` and `100`

#### Scenario: Persistent default layer
- **WHEN** `0x52E2` is mapped and layer 2 is named `Nav`
- **THEN** the face is the pin icon, the layer operation is `df`, the target layer is 2, and the resolved caption is `Nav`

#### Scenario: Layer with modifiers
- **WHEN** `0x5000 + (2 << 5) + 0x02` (layer 2, left Shift), `0x5000 + (1 << 5) + 0x11` (layer 1, right Ctrl) and `0x5000 + (3 << 5)` (layer 3, no modifier) are mapped and layer 2 is named `Nav`
- **THEN** the face is the layered icon, the layer operation is `lm`, the target layers are 2, 1 and 3, the captions are `⇧`, `R⌃` and none, and the resolved caption of the first stays `⇧`, not `Nav`

#### Scenario: One-shot mods unchanged
- **WHEN** `0x52A2`, `0x52B2` and `0x52A0` are mapped
- **THEN** the first two keep their existing Shift legends and `0x52A0` is the hex fallback

#### Scenario: No fixture code of the specials falls back
- **WHEN** the 22 special codes of the fixture are mapped
- **THEN** none is a fallback and none is destructive, and the coverage test's pending list is empty

#### Scenario: New legends fit the cap
- **WHEN** each new legend, with `TD(0)`, `TD(99)`, `TD(100)`, `PDF` and the `LM` keys, is drawn at scale 0.6 and at scale 1.0
- **THEN** every text line of face and caption is at most 4 characters (except the `LM` caption) and, in the rendered image, is not truncated, except an `LM` caption of three or more modifier glyphs (all of them at scale 0.6, only `R⇧⌃⌥⌘` at scale 1.0), which is the accepted exception, and `Make` (`0x7C14`), which the `LegendFit` measurement flags as borderline at scale 0.6 but which the rendered image shows whole; an `LM` caption of one modifier is never truncated
