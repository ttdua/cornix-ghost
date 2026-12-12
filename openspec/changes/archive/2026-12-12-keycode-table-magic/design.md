## Context

`KeycodeLegends.legend(for:custom:)` switches on code ranges; `Boot` (`0x7C00`) and `EEPR` (`0x7C03`) are single `case` lines and everything else in `0x7000-0x7FFF` except macro and custom keycodes falls to hex. Issue #31 needs about 100 more codes over three PRs, plus dynamic families (`TD(n)`, `PDF(n)`, `LM`) in PR 3.

## Goals / Non-Goals

**Goals:** one table mechanism for all special codes; magic legends; an enumeration test over the 310 Entropy codes.

**Non-Goals:** lighting and specials rows (PRs 2 and 3), moving basic, modifier, layer or macro resolvers into the table, tap-dance or macro names, Bluetooth keys.

## Decisions

- **Row table with ranges.** `LegendTable.rows` is an array of `(range: ClosedRange<UInt16>, make: (UInt16) -> Legend)`; `LegendTable.legend(for:)` returns the first matching row or nil. Single codes use one-element ranges and ignore the argument. Chosen over a flat dictionary because PR 3's dynamic ranges would need hundreds of generated entries or a second mechanism.
- **Family helper for magic codes.** A helper `family(base:face:captions:)` emits one row per caption at consecutive codes; interleaved families (`0x7005-0x7008`) are two calls, one per side.
- **Delegation order.** `KeycodeLegends` keeps its resolvers for basic, mods, mod-tap, layer-tap, layer keys, macro and custom keycodes; the `default` branch asks the table only for codes in `0x7000-0x7FFF`, then falls back to hex. PR 3 widens this when it adds `TD`, `PDF` and `LM` (their ranges `0x5000-0x51FF`, `0x5700-0x57FF`, `0x52E0-0x52FF` are not special codes; `0x52A0-0x52BF` is claimed today by the layer-key resolver, so PR 3 must change that routing). Macro `0x7700-0x777F` and custom `0x7E00-0x7E3F` match earlier, so the table cannot shadow them.
- **Not destructive.** Magic keys change a runtime setting only; the destructive outline stays for `Boot`, `EEPR` and Cornix clears.
- **Coverage fixture.** `entropy-keycodes.csv` lists `code,QMK_NAME` per line, written from the QMK keycode list (facts only). The test resolves each code and subtracts a `pendingCodes` set that lists, literally, the fixture codes that still fall back after this change (lighting, the remaining specials, and the dynamic and one-shot codes that really resolve to hex today); the test also fails when a pending code already has a legend. PR 2 and PR 3 delete their entries, PR 3 leaves it empty. The fixture lives in `spike/fixtures/` next to the other fixtures, so `Fixtures.swift` loads it and `Package.swift` needs no resource entry.

## Risks / Trade-offs

- [Pair glyphs unclear at scale 0.6] → width test at 0.6 and 1.0 plus a PNG render check against the fixture layers.
- [Fixture count differs from the issue's 310, or the QMK list is not exactly Entropy's assignable set] → the fixture is built from the QMK code and name list for the 310 codes Entropy defines; the test asserts the count, and a mismatch is reported to the user before the spec number is changed. After this change 62 fixture codes still fall back (7 backlight, 20 RGB, 13 RGB matrix, 22 specials), not the issue's 99, because the magic range and `Boot`/`EEPR` are now covered; no `TD`, `PDF`, `LM` or one-shot code falls back.
- [Closure rows less inspectable than data] → keep closures to range-offset arithmetic only.

## Migration Plan

Pure code and test change; revert the commit to roll back.
