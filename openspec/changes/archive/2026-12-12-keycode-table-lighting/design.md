## Context

PR 1 (#45) added `LegendTable` with a `family(base:face:captions:)` helper and an Entropy coverage test with a `pendingCodes` list. The view fits each legend line with `LegendFit.fit` (`KeyView.legendFits`): width `key.w * unit - 0.18 * unit`, of which 96 % is usable, base size raised to the 6 pt floor. At scale 0.6 (`unit = 20`) the face (`5.2` pt nominal) and the caption (`3` pt nominal) both draw at 6 pt in about 15.7 pt of width. The PR 1 fit test measures at nominal size, so it passes text that the view truncates.

## Goals / Non-Goals

**Goals:** the 40 lighting legends from `brainstorm.md`; a test that fails when any lighting legend would be truncated or abbreviated by the view at 0.6 or 1.0.

**Non-Goals:** the specials, `TD`, `PDF`, `LM` and one-shot codes (PR 3); changing magic legends or `LegendFit`; codes between the lighting families.

## Decisions

- **Four `family` calls, no new helper.** `BL` at `0x7800` (7 captions), `RGB` at `0x7820` (11 controls) and at `0x782B` (9 presets), `RM` at `0x7840` (13). Appended to `LegendTable.rows` as `lightingRows`, after `magicRows`; ranges do not overlap.
- **Real-fit test scoped to lighting codes.** It calls `KeyView.legendFits(for:key:unit:)` on a 1u key at `unit = round(34 * scale)` and asserts each face line and the caption are not truncated and keep their text (no short form). Scoped to the 40 lighting codes because under this check `Undo`, `Hand`, `L⌥⌘`, `R⌃⌘` (magic) and `EEPR` (16.0-16.2 pt against 15.7) report truncation, although the PR 1 PNG review showed them whole: the 4 % margin is conservative. Fixing them is out of scope; it is recorded as a risk. This narrows the brainstorm's "every table legend" to the lighting codes. Calling `legendFits` rather than `LegendFit.fit` directly keeps the test on the exact width and base sizes the view uses.
- **PNG dump.** `dumpMagicRow` becomes a shared helper `dumpRow(codes:folder:name:)`; a new `dumpLightingRow` writes `/tmp/lighting-legends/lighting-{0.6,1.0}.png` under `CORNIX_DUMP_KEYS=1`. Reviewed by eye before verify.
- **Golden list** of the 40 codes lives in `LightingLegendTests`, copied from the spec table, with non-fallback and non-destructive checks and fallback checks for the first codes after each family (`0x7807`, `0x781F`, `0x7834`, `0x783F`, `0x784D`).

## Risks / Trade-offs

- [`NSFont` measure differs from SwiftUI] → the lighting legends keep at least 1.5 pt headroom at 0.6 (widest `Next` 14.2 against 15.7) and the PNG dump is checked.
- [Magic and `EEPR` legends sit over the fit margin] → not changed here; reported in the PR as a follow-up for the margin or those legends.
- [Rebase on `main` after #45] → this change touches only rows and tests that #45 adds; a rebase is expected to be clean.

## Migration Plan

Code and test only; revert the commit to roll back.
