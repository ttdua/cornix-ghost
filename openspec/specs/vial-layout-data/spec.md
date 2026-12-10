# vial-layout-data Specification

## Purpose

The cached Vial layout the ghost draws: the `VialLayout` model, keyboard geometry built from the definition's KLE JSON, the on-disk layout cache, and a debug-only fixture import. It does not talk to the keyboard itself; `vial-protocol` and `keyboard-session` fill and refresh the cache.

## Requirements

### Requirement: VialLayout model
The app SHALL define a `Codable` `VialLayout` holding the keyboard UID, name, firmware label, matrix rows and columns, the keymap as `[layer][row][col]` of `UInt16`, the custom keycodes (name, title, short name) and the KLE keymap JSON, and SHALL build it from a Vial definition JSON and a raw keymap buffer (big-endian `UInt16` per position, layer-major, then row, then column).

#### Scenario: Fixture decodes to a layout
- **WHEN** `cornix-vial-definition.json` and `cornix-keymap.bin` are decoded
- **THEN** the layout has 8 rows, 7 columns, 10 layers and 8 custom keycodes, and firmware label "V1.12"

#### Scenario: Keymap buffer size mismatch
- **WHEN** the keymap buffer is empty or its length is not a multiple of `rows × cols × 2` (layers = length ÷ (rows × cols × 2))
- **THEN** decoding fails with an error instead of producing a partial layout

### Requirement: KLE geometry
`KLEGeometry` SHALL convert the KLE keymap JSON into keys with x, y, width, height, rotation angle, rotation origin and matrix row and column. It MUST skip encoder entries (label index 9 equal to `e`) and entries whose layout-option label (index 3, `option,choice`) has a choice other than 0. Rows 0–3 SHALL be the left half and rows 4–7 the right half. Labels at other indices (for example the trailing `1` at index 4 on `0,0`) MUST NOT remove a key.

#### Scenario: Fixture key set
- **WHEN** the fixture definition is converted
- **THEN** exactly 50 keys are returned, one per distinct matrix position that the definition places (the 8×7 matrix has 56 positions; 6 are unused), and the four encoder entries are absent

#### Scenario: Rotated thumb keys
- **WHEN** the entry `3,4` (rotation 11.93 about its origin) is converted
- **THEN** the key carries that rotation angle and origin

#### Scenario: Non-default layout option
- **WHEN** a synthetic KLE entry has label index 3 equal to `0,1`
- **THEN** it is skipped, while an entry with `0,0` there is kept

#### Scenario: Extra label at index 4
- **WHEN** the fixture entry `0,0` with a label at index 4 is converted
- **THEN** the key is kept

#### Scenario: Halves
- **WHEN** a key has matrix row 2 or row 6
- **THEN** it is reported as left half or right half respectively

### Requirement: Layout cache
`LayoutCache` SHALL store each layout as `~/Library/Application Support/CornixGhost/layouts/<uid>.json` plus a "last used UID" record (a `last-used` text file beside `layouts/`), SHALL load the last-used layout on launch, and MUST round-trip a layout without loss (`VialLayout` is `Equatable`). A missing or unreadable file MUST yield no layout rather than an error dialog or crash.

#### Scenario: Round trip
- **WHEN** a layout is saved and loaded back
- **THEN** the loaded value equals the saved one

#### Scenario: Last used UID
- **WHEN** two layouts are saved and the second is marked last used
- **THEN** loading on launch returns the second

#### Scenario: Corrupt or missing file
- **WHEN** the last-used file is missing or contains invalid JSON
- **THEN** no layout is returned and the app keeps the placeholder ghost

### Requirement: Debug fixture import
A debug build SHALL accept `--import-fixture <dir>`, which reads `cornix-vial-definition.json` and `cornix-keymap.bin` from `<dir>`, saves the layout to the cache as last used under the fixture UID `ea4c379db209bcb9` (the definition carries none; this is the UID of the keyboard the fixtures came from), and exits with status 0. If a file is missing or invalid it MUST print the reason to stderr and exit with a non-zero status without touching the cache. Release builds MUST NOT include the flag.

#### Scenario: Import seeds the cache
- **WHEN** a debug build runs with `--import-fixture spike/fixtures`
- **THEN** a layout file `ea4c379db209bcb9.json` exists in the cache and the next launch shows it

#### Scenario: Import failure
- **WHEN** `--import-fixture` points at a directory without the fixture files
- **THEN** an error is printed to stderr, the exit status is non-zero and the cache is unchanged

#### Scenario: Release build
- **WHEN** a release build runs with `--import-fixture <dir>`
- **THEN** the flag is ignored and the app starts normally

### Requirement: Layout date
`LayoutCache` SHALL report the date of a stored layout as the modification time of its `layouts/<uid>.json` file, and nothing in the cache format or `VialLayout` SHALL carry it. The date therefore means when the layout was last saved; the session saves only a changed layout (see `keyboard-session`).

#### Scenario: Date of stored layout
- **WHEN** a layout is saved
- **THEN** the cache reports a date within a second of the save

#### Scenario: No file
- **WHEN** no layout is stored for the UID
- **THEN** the date is nil
