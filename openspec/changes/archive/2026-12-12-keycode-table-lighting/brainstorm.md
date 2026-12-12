## Design Summary

Issue #46 (#31 PR 2 of 3). The 40 QMK lighting keycodes in the Entropy fixture (`0x7800-0x7806`, `0x7820-0x7833`, `0x7840-0x784C`) get readable legends instead of the hex fallback, as rows of the `LegendTable` that PR 1 (`keycode-table-magic`, #45) introduced. No new mechanism.

Specs touched:
- `keycode-legends` / "QMK v6 keycode legends": "An unrecognised keycode MUST map to its hex form" stays; the 40 lighting codes stop being unrecognised.
- `keycode-legends` / "Table-driven special keycode legends" (added by #45): its pending list shrinks by the 40 lighting codes; nothing else changes.
- New requirement "Lighting keycode legends" with a normative golden list of the 40 codes.

Rule, as for magic keys: the face names the light (`BL` backlight, `RGB` underglow, `RM` RGB Matrix), the caption names the action. Every line at most 4 characters, no truncation at scale 0.6 and 1.0. Not destructive.

| Codes | QMK | Face | Captions in code order |
|---|---|---|---|
| `7800-7806` | `BL_ON OFF TOGG DEC INC STEP BRTG` | `BL` | `On` `Off` `Tog` `-` `+` `Step` `Brth` |
| `7820-782A` | `RGB_TOG MOD RMOD HUI HUD SAI SAD VAI VAD SPI SPD` | `RGB` | `Tog` `Next` `Prev` `H+` `H-` `S+` `S-` `V+` `V-` `Sp+` `Sp-` |
| `782B-7833` | `RGB_M_P B R SW SN K X G T` | `RGB` | `Pln` `Brth` `Rain` `Swrl` `Snak` `Knit` `Xms` `Grad` `Test` |
| `7840-784C` | `RM_ON OFF TOGG NEXT PREV HUEU HUED SATU SATD VALU VALD SPDU SPDD` | `RM` | `On` `Off` `Tog` `Next` `Prev` `H+` `H-` `S+` `S-` `V+` `V-` `Sp+` `Sp-` |

Measured finding (NSFont, rounded medium, the `LegendFit` path the view uses): at scale 0.6 the face and caption are both raised to the 6 pt floor and the usable width is about 15.7 pt. `Spd+` (16.2), `Mode`, `Rbow` and `Xmas` (16.9) do not fit; `Spd-` (15.1), `Next` (14.2), `Step` (14.1), `Rain` (13.4), `Sp+` (12.3) fit. The width test of PR 1 checks the nominal size (`0.15 * unit`, about 3 pt at 0.6), so it cannot see this; the floor is the binding limit.

## Alternatives Considered

### Alternative A: `RGB` face, preset name as caption (chosen)
- **Approach**: presets are one more `RGB` family; the caption is the preset name.
- **Pros**: one rule for all 40 codes (face = which light, caption = what it does); all names fit at 0.6.
- **Cons**: the preset name is drawn at the caption position, so it reads smaller at scale 1.0.
- **Why not chosen**: n/a, agreed approach.

### Alternative B: Preset name as face, `RGB` as caption
- **Approach**: invert face and caption for the nine presets.
- **Pros**: preset name more prominent at scale 1.0.
- **Cons**: breaks the face/caption rule of the other 31 lighting codes and the magic keys; at 0.6 the floor makes widths identical, so the same short forms (`Xms`, `Rain`) are needed anyway.
- **Why not chosen**: inconsistency for no legibility gain at 0.6.

### Alternative C: Caption glyphs (`☀`, `◐`, `⇥`) instead of text
- **Approach**: icons or glyphs for hue, saturation, speed.
- **Pros**: shorter.
- **Cons**: not obvious at a glance; the #31 design rules ask for `H+`, `S+`, `V+`, `Spd+` text.
- **Why not chosen**: readability; text fits once `Spd±` becomes `Sp±`.

## Agreed Approach

Alternative A. The 40 codes become rows of `LegendTable` through the existing family helper (one face, one caption per consecutive code). The lighting codes leave the pending list of the Entropy coverage test.

Legibility is checked two ways:
- an automated test that runs every table legend through the real fit (`LegendFit.fit` at the cap width, with the 6 pt floor) at scales 0.6 and 1.0 and fails if a line is truncated or replaced by a short form;
- a manual PNG dump of the lighting row at scales 0.6 and 1.0 (`CORNIX_DUMP_KEYS=1`, same pattern as `dumpMagicRow`), inspected before the change is finished.

## Key Decisions

- `Spd+`/`Spd-` from the #31 rules become `Sp+`/`Sp-` because `Spd+` is truncated at 0.6.
- Preset short names: `Pln`, `Brth`, `Rain`, `Swrl`, `Snak`, `Knit`, `Xms`, `Grad`, `Test` (`Xmas` and `Rbow` do not fit at 0.6).
- Backlight brightness down/up are `-` and `+`; `BL_STEP` is `Step`; `BL_BRTG` (breathing toggle) is `Brth`, the same word as the Breathe preset.
- `RGB_MOD`/`RGB_RMOD` and `RM_NEXT`/`RM_PREV` all use `Next`/`Prev`.
- Not destructive: lighting keys change a runtime setting only.
- The 137 fixture goldens and the 35 magic legends stay unchanged; only the 40 codes listed above are claimed. Codes between the lighting families (`0x7807-0x781F`, `0x7834-0x783F`, `0x784D+`) keep the hex fallback.
- The existing width test is kept; the stricter fit test is added beside it.

## Open Questions

- Whether `Pln` reads as "Plain" on a real cap; default `Pln`, revisit after the PNG review.
- Depends on #45: the worktree is based on `change/issue-31`; rebase on `main` once #45 merges.
