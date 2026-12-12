## Design Summary

Issue #31 (PR 1 of 3). Two things land together:

1. **Data-driven keycode table.** The hand-written `switch` in `KeycodeLegends.legend(for:custom:)` and the ad-hoc `Boot`/`EEPR` cases are replaced, for the `0x7000–0x7FFF` special region, by one table: a row maps a code or a code range to a face and a caption. A new code is one row. Basic keys, modifier wrappers, mod-tap, layer keys, macro and custom keycodes keep their existing resolvers (their goldens must not move). PRs 2 (lighting) and 3 (specials, `TD`/`PDF`/`LM`/`OSM`) only add rows.
2. **Magic keycodes `0x7000–0x7022` (35 codes)** get readable legends instead of hex.

Existing requirement touched: `keycode-legends` / "QMK v6 keycode legends" ends with "An unrecognised keycode MUST map to its hex form". The change keeps that rule but narrows what is unrecognised: the 35 magic codes are now recognised. `Boot` (`0x7C00`) and `EEPR` (`0x7C03`) are specified elsewhere in that spec and keep their legends and destructive flag unchanged.

Legends (face / caption; every line at most 4 characters, macOS wording, no `Win`):

| Codes | Meaning | Face | Caption |
|---|---|---|---|
| `7000/7001/7002` | swap / unswap / toggle Ctrl-Caps | `⌃⇪` | `⇄` / `Undo` / `Tog` |
| `7003/7004` | Caps Lock as Control off / on | `Cap` | `Off` / `On` |
| `7005/7006/7007/7008` | swap left Alt-GUI, unswap left, swap right, unswap right | `L⌥⌘` / `L⌥⌘` / `⌥⌘` / `⌥⌘` | `⇄` / `Undo` / `R⇄` / `R↶` |
| `7009/700A/700B` | GUI on / off / toggle | `⌘` | `On` / `Off` / `Tog` |
| `700C/700D` | grave-Esc swap / unswap | `` `⎋ `` | `⇄` / `Undo` |
| `700E/700F/7010` | backslash-backspace swap / unswap / toggle | `\⌫` | `⇄` / `Undo` / `Tog` |
| `7011/7012/7013` | NKRO on / off / toggle | `NKR` | `On` / `Off` / `Tog` |
| `7014/7015/7016` | Alt-GUI swap / unswap / toggle | `⌥⌘` | `⇄` / `Undo` / `Tog` |
| `7017/7018` | LCtrl-LGUI swap / unswap | `L⌃⌘` | `⇄` / `Undo` |
| `7019/701A` | RCtrl-RGUI swap / unswap | `R⌃⌘` | `⇄` / `Undo` |
| `701B/701C/701D` | Ctrl-GUI swap / unswap / toggle | `⌃⌘` | `⇄` / `Undo` / `Tog` |
| `701E/701F` | EE_HANDS left / right | `Hand` | `L` / `R` |
| `7020/7021/7022` | Esc-Caps swap / unswap / toggle | `⎋⇪` | `⇄` / `Undo` / `Tog` |

Magic keys are not destructive (they change a runtime setting, not data); no red outline.

## Alternatives Considered

### Alternative A: Row table with range generators (chosen)
- **Approach**: `LegendTable` holds rows `(codes: ClosedRange<UInt16>, legend: (UInt16) -> Legend)`; single codes are one-element ranges. `legend(for:)` looks the code up before falling back to hex.
- **Pros**: one row per new code or family; ranges cover `TD(n)`, `PDF(n)`, `LM` in PR 3 without 256 rows; table is plain data, easy to test by enumeration.
- **Cons**: closures in rows are slightly less "pure data" than a dictionary.
- **Why not chosen**: n/a, this is the agreed approach.

### Alternative B: Flat `[UInt16: Legend]` dictionary
- **Approach**: one literal dictionary for every special code.
- **Pros**: simplest; no closures.
- **Cons**: dynamic ranges (`TD(n)`, `LM`) need hundreds of generated entries or a second mechanism, so PR 3 would add a second path.
- **Why not chosen**: does not give one mechanism for the whole issue.

### Alternative C: Keep the `switch`, add cases
- **Approach**: add `case 0x7000...0x7022` branches.
- **Pros**: smallest diff now.
- **Cons**: the issue asks for the refactor; every later code grows the `switch`; goes against the "new code is one row" goal.
- **Why not chosen**: contradicts the proposal.

## Agreed Approach

Alternative A. A new file `Sources/CornixGhost/LegendTable.swift` holds the rows and the lookup; `KeycodeLegends.legend(for:custom:)` delegates `0x7000…0x7FFF` codes that no other range claims to it (macro `0x7700–0x777F` and custom `0x7E00–0x7E3F` keep their resolvers) and falls back to hex when the table has no row. `Boot` and `EEPR` move into the table. The magic rows are written as small family helpers (`swap`, `undo`, `tog`) so the 35 codes stay about a dozen lines of data.

An acceptance test enumerates Entropy keycodes from a checked-in fixture of `code,QMK name` lines (facts only: no Entropy code or labels) and fails when any resolves to hex. Because PRs 2 and 3 are still pending, the test carries an explicit "pending ranges" list (lighting, specials, dynamic) that shrinks per PR; PR 3 empties it. The fixture covers all 310 static codes from the start so later PRs add no fixture lines.

## Key Decisions

- Magic legends follow the table above: pair glyphs as face, `⇄`/`Undo`/`Tog` or `On`/`Off` as caption; `NKR` and `Hand` as text faces.
- The face for Caps-as-Control is the text `Cap` (a distinct face from the Ctrl-Caps swap pair, so the two cannot be confused at a glance).
- Left/right variants keep the `L`/`R` marker in the face, except right Alt-GUI, whose marker moves into the caption (`R⇄`, `R↶`) because `R⌥⌘` is truncated at scale 0.6. `Swap` became `⇄`, `CapC` became `Cap` and `NKRO` became `NKR` for the same reason (found on the 0.6 render, not by the width test).
- Not destructive: no outline on magic keys.
- Goldens of the 137 fixture codes stay unchanged; the table only claims codes that currently fall back to hex plus `Boot`/`EEPR`.
- Legibility: text faces at most 4 characters per line, captions at most 4; a test checks the width budget at scales 0.6 and 1.0 like the existing "Composed legends fit the cap" scenario.

## Open Questions

- Source of the 310-code fixture: extract code/name pairs from Entropy's `src/keycode.rs` (facts only) or from QMK's keycode list. Default: QMK names and values, cross-checked against the issue's counts.
- Whether `⇪→⌃`-style arrows read better than `Cap` on a real cap; default `Cap`, revisit if it looks cramped at scale 0.6.
