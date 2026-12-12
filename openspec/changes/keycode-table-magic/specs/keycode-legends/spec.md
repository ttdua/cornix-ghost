## ADDED Requirements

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
The 35 QMK magic keycodes `0x7000-0x7022` SHALL have a legend made of a pair or name face and a state caption, shown in macOS wording and never as hex. Ctrl-Caps swap, unswap and toggle (`0x7000-0x7002`) SHALL show `⌃⇪` with caption `Swap`, `Undo` and `Tog`. Caps Lock as Control off and on (`0x7003`, `0x7004`) SHALL show `CapC` with caption `Off` and `On`. Left Alt-GUI swap (`0x7005`) and unswap (`0x7006`) SHALL show `L⌥⌘`, and right Alt-GUI swap (`0x7007`) and unswap (`0x7008`) `R⌥⌘`, with caption `Swap` and `Undo`. GUI on, off and toggle (`0x7009-0x700B`) SHALL show `⌘` with caption `On`, `Off` and `Tog`. Grave-Esc swap and unswap (`0x700C`, `0x700D`) SHALL show `` `⎋ `` with caption `Swap` and `Undo`. Backslash-backspace swap, unswap and toggle (`0x700E-0x7010`) SHALL show `\⌫` with caption `Swap`, `Undo` and `Tog`. NKRO on, off and toggle (`0x7011-0x7013`) SHALL show `NKRO` with caption `On`, `Off` and `Tog`. Alt-GUI swap, unswap and toggle (`0x7014-0x7016`) SHALL show `⌥⌘` with caption `Swap`, `Undo` and `Tog`. Left Ctrl-GUI swap and unswap (`0x7017`, `0x7018`) SHALL show `L⌃⌘`, and right (`0x7019`, `0x701A`) `R⌃⌘`, with caption `Swap` and `Undo`. Ctrl-GUI swap, unswap and toggle (`0x701B-0x701D`) SHALL show `⌃⌘` with caption `Swap`, `Undo` and `Tog`. EE_HANDS left and right (`0x701E`, `0x701F`) SHALL show `Hand` with caption `L` and `R`. Esc-Caps swap, unswap and toggle (`0x7020-0x7022`) SHALL show `⎋⇪` with caption `Swap`, `Undo` and `Tog`. Magic keys SHALL NOT be flagged destructive.

#### Scenario: Swap, undo and toggle captions
- **WHEN** `0x7000`, `0x7001` and `0x7002` are mapped
- **THEN** the face is the text `⌃⇪` in all three and the captions are `Swap`, `Undo` and `Tog`

#### Scenario: On and off captions
- **WHEN** `0x7003`, `0x7004`, `0x7009`, `0x700A`, `0x7011` and `0x7012` are mapped
- **THEN** the faces are `CapC`, `CapC`, `⌘`, `⌘`, `NKRO` and `NKRO` and the captions are `Off`, `On`, `On`, `Off`, `On` and `Off`

#### Scenario: Left and right variants
- **WHEN** `0x7005`, `0x7006`, `0x7007`, `0x7017` and `0x7019` are mapped
- **THEN** the faces are `L⌥⌘`, `L⌥⌘`, `R⌥⌘`, `L⌃⌘` and `R⌃⌘`, with captions `Swap`, `Undo`, `Swap`, `Swap` and `Swap`

#### Scenario: EE_HANDS
- **WHEN** `0x701E` and `0x701F` are mapped
- **THEN** the face is `Hand` and the captions are `L` and `R`

#### Scenario: Every magic code has its legend
- **WHEN** each code from `0x7000` to `0x7022` is mapped
- **THEN** its face and caption equal the entry of a checked-in golden list of all 35 codes that follows the requirement text, and none is a fallback or has `isDestructive` set

#### Scenario: First code after the magic range
- **WHEN** `0x7023` is mapped
- **THEN** its legend is the hex form flagged as fallback
