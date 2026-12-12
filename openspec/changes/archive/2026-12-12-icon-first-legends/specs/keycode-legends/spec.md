## MODIFIED Requirements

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

