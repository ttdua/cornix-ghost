## MODIFIED Requirements

### Requirement: Table-driven special keycode legends
Legends for the QMK special keycodes in `0x7000-0x7FFF`, and for the dynamic `TD`, `PDF` and `LM` ranges `LM` `0x5000-0x51FF`, `PDF` `0x52E0-0x52FF` and `TD` `0x5700-0x57FF`, that no other range of `KeycodeLegends` claims SHALL come from one data table whose rows map a keycode or a keycode range to a face and an optional caption, `Boot` (`0x7C00`) and `EEPR` (`0x7C03`) SHALL be rows of this table with the legends and destructive flag they already have. Macro (`0x7700-0x777F`) and custom (`0x7E00-0x7E3F`) keycodes SHALL keep their own resolvers, and a keycode with no row SHALL map to its hex form flagged as fallback. A checked-in fixture SHALL list the 310 keycodes Entropy can assign, as code and QMK name only, and a test SHALL fail when any of them resolves to the hex fallback, except the codes of a declared pending list in that test that names the ranges of the later changes; the test SHALL also fail when a code of the pending list already has a legend, so the list shrinks with each change. Each text line of a new legend SHALL be at most 4 characters; the one exception is the modifier caption of an `LM` key, which has no fixed length and SHALL fit the cap width. This change widens the gate of the table from `0x7000-0x7FFF` to `0x5000-0x7FFF`; the resolvers for basic keys, modifier wrappers, mod-tap, layer-tap, layer keys (`0x5200-0x52DF`, which keeps the one-shot mods `0x52A0-0x52BF`), macro and custom keycodes SHALL still run first, and any code of the gate without a row (for example `0x5300-0x56FF` and `0x5800-0x6FFF`) stays the hex fallback. The pending list of the coverage test SHALL no longer name the specials `0x7C02-0x7C7B`; the 310-code count and the lighting codes of the pending list are unchanged.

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
- **THEN** none is a fallback unless it is in the declared pending list, which holds no code of `0x7C02-0x7C7B`, and the fixture holds exactly 310 distinct codes

#### Scenario: Special legends fit the cap
- **WHEN** each table legend is drawn at scale 0.6 and at scale 1.0
- **THEN** every text line of its face (nominal size `0.26 * unit`) and caption (`0.15 * unit`) has at most 4 characters (an `LM` caption is checked for width only) and is at most `0.82 * unit` wide, with `unit = round(34 * scale)`

#### Scenario: Gate widened without shadowing
- **WHEN** `0x5700`, `0x52E0`, `0x5000`, `0x5300` and `0x5800` are mapped, and `0x5221` (`MO(1)`) and `0x52A2` (one-shot Shift) are mapped
- **THEN** the first three have table legends, `0x5300` and `0x5800` are the hex fallback, and `0x5221` and `0x52A2` keep their layer-key legends

---

## ADDED Requirements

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
- **THEN** none is a fallback and none is destructive, and the coverage test's pending list holds only lighting codes

#### Scenario: New legends fit the cap
- **WHEN** each new legend, with `TD(0)`, `TD(99)`, `TD(100)`, `PDF` and the `LM` keys, is drawn at scale 0.6 and at scale 1.0
- **THEN** every text line of face and caption is at most 4 characters (except the `LM` caption) and, in the rendered image, is not truncated, except an `LM` caption of three or more modifier glyphs (all of them at scale 0.6, only `R⇧⌃⌥⌘` at scale 1.0), which is the accepted exception, and `Make` (`0x7C14`), which the `LegendFit` measurement flags as borderline at scale 0.6 but which the rendered image shows whole; an `LM` caption of one modifier is never truncated
