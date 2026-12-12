## Why

Entropy can assign 310 static keycodes, but 99 of them resolve to a hex fallback such as `0x7000` on the ghost, so a future keymap shows unreadable keys. The special-code resolver is a hand-written `switch` with ad-hoc cases, so each new code costs a new branch. A data-driven table makes every later code one row, and the 35 QMK magic codes `0x7000-0x7022` are the first to use it (PR 1 of 3 for issue #31).

## What Changes

- Add a data-driven legend table (code or code range to face and caption) and route the `0x7000-0x7FFF` special codes through it. `Boot` and `EEPR` move into the table with unchanged legends and destructive flag.
- Give the 35 magic codes `0x7000-0x7022` readable legends: pair glyphs with a `Swap`, `Undo`, `Tog`, `On` or `Off` caption, `NKRO`, `CapC` and `Hand`.
- Add a checked-in fixture of the 310 Entropy keycodes (code and QMK name only) and a test that fails when a code outside the still-pending ranges resolves to hex. PRs 2 and 3 shrink the pending list.
- The hex fallback stays for every code outside the table. The 137 fixture golden legends do not change.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `keycode-legends`: adds the requirements "Table-driven special keycode legends" and "Magic keycode legends". The existing "QMK v6 keycode legends" and "Destructive key flag" requirements are not edited; the unknown-keycode rule still holds for codes outside the table.

## Impact

- Code: new `Sources/CornixGhost/LegendTable.swift`; `KeycodeLegends.swift` delegates special codes to it.
- Tests: new `LegendTableTests`, `EntropyKeycodeCoverageTests`, a fixture file under `Tests/CornixGhostTests`; legend-fit test extended to the magic codes.
- No dependency, no protocol, no performance impact (a static table lookup).
