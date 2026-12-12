## Design Summary

Issue #47 (PR 3 of 3 of #31). After PR 1 (#45, `LegendTable`), 22 Entropy codes in `0x7C00-0x7C7B` still show hex, and the dynamic families `TD(n)`, `PDF(n)`, `LM(layer,mods)` are not resolved at all. This change adds table rows for all of them and empties the specials part of `pendingCodes` (only lighting, PR 2 / #46, stays pending).

Measured on `main` (`2f6bc55`):

- The 22 fixture codes `0x7C02, 0x7C14-0x7C16, 0x7C18-0x7C1E, 0x7C52-0x7C57, 0x7C59, 0x7C73, 0x7C79-0x7C7B` all resolve to hex.
- `TD` `0x5700-0x57FF`, `LM` `0x5000-0x51FF` and `PDF` `0x52E0-0x52FF` resolve to hex; none is in the Entropy fixture, and the table gate (`0x7000-0x7FFF`) excludes them.
- One-shot mods `0x52A1-0x52BF` already have legends (`oneShotMods` in the layer-key resolver). Only `0x52A0` (one-shot with no modifier) is hex; it stays hex because no real keymap uses it.

Existing requirements involved (`keycode-legends`): "QMK v6 keycode legends" (hex fallback for unrecognised codes; layer keys carry operation and target layer), "Destructive key flag" (only `Boot`, `EEPR`, `CLR_BT`, `CLR_PEER`), "Fixture legends" (no fixture code falls back). The change narrows what is unrecognised and adds an `LM` layer operation; it alters no other specified legend, and the 137 fixture goldens stay unchanged.

The user's direction: these keys are rare and cryptic, so the face is an **icon that stands for the function, with a small text caption** that names it. Keys of one family share an icon.

| Codes | Meaning | Face | Caption |
|---|---|---|---|
| `7C02` `DB_TOGG` | debug toggle | `ladybug` | `Dbg` |
| `7C14` `QK_MAKE` | build firmware | `hammer` | `Make` |
| `7C15` `KC_ASTG` | auto-shift toggle | `textformat.size` | `Auto` |
| `7C16` `KC_GESC` | grave / Esc | Esc icon | `` ` `` |
| `7C18/7C1A/7C1C` | space-cadet left ctrl / shift / alt + `(` | text `(` | `⌃` / `⇧` / `⌥` |
| `7C19/7C1B/7C1D` | space-cadet right ctrl / shift / alt + `)` | text `)` | `R⌃` / `R⇧` / `R⌥` |
| `7C1E` `KC_SFTENT` | right shift, Enter on tap | Enter icon | `R⇧` |
| `7C52` `CMB_TOG` | combos toggle | `square.on.square` | `Cmb` |
| `7C53` / `7C54` | dynamic macro record 1 / 2 | `record.circle` | `1` / `2` |
| `7C55` | dynamic macro stop | `stop.circle` | `Stop` |
| `7C56` / `7C57` | dynamic macro play 1 / 2 | `play.circle` | `1` / `2` |
| `7C59` `QK_LOCK` | key lock | `lock.fill` | `Key` |
| `7C73` | Caps Word toggle | `textformat.abc` | `Cap` |
| `7C79` / `7C7A` | repeat key / alternate repeat | `repeat` | `Rpt` / `Alt` |
| `7C7B` | layer lock | `lock` | `Lyr` |
| `TD(n)` `5700-57FF` | tap dance slot n | `hand.tap` | `TD`+n below 10, bare n from 10 |
| `PDF(n)` `52E0-52FF` | persistent default layer | `pin` | layer name; layer op `df`, target n |
| `LM(l,m)` `5000-51FF` | layer + modifiers | `square.stack.3d.up` | modifier symbols; layer op `lm`, target l |

None of these is destructive (`QK_MAKE` builds on the host and `DB_TOGG` toggles a runtime flag; neither loses data), so no red outline.

## Alternatives Considered

### Alternative A: Rows in `LegendTable` plus a wider gate (chosen)
- **Approach**: every code or family is a row (generators for `TD`, `PDF`, `LM`); `Range.special` is widened to `0x5000-0x57FF ∪ 0x7000-0x7FFF`; resolvers for macro, custom, layer key, layer-tap and mod-tap keep running first.
- **Pros**: one mechanism, as PR 1 intended; new codes are rows; tests enumerate rows.
- **Cons**: the gate now overlaps ranges owned by `layerKeys` (`0x5200-0x52DF`), so order matters and needs a test.
- **Why not chosen**: n/a, agreed approach.

### Alternative B: Text-only legends (`Make`, `Dbg`, `TD3`)
- **Approach**: text faces like the magic keycodes in PR 1.
- **Pros**: no new icons, smallest diff.
- **Cons**: abbreviations of rare keys are hard to decode (user's objection).
- **Why not chosen**: user asked for icon plus small caption.

### Alternative C: Handle the dynamic families in dedicated resolvers
- **Approach**: `TD`, `PDF`, `LM` as new resolvers beside `layerKey`, not in the table.
- **Pros**: no gate change.
- **Cons**: a second path next to `LegendTable`, against the goal of PR 1.
- **Why not chosen**: splits the mechanism again.

## Agreed Approach

Alternative A, with icon-plus-caption legends from the table above. New `KeyIcon` cases and SF Symbol names are added for `ladybug`, `hammer`, `autoshift`, `combo`, `record`, `stopCircle`, `playCircle`, `capsWord`, `repeat`, `lock`, `keyLock`, `tapDance`, `pin` and `layerMods`. Space-cadet keys keep the typed bracket as a text face (it is the character the key sends) with the hold modifier as caption, like mod-tap. `LM` is a new `LayerOp` so the layer tint and the target-layer data work as for `LT`. Every legend is checked on the rendered PNG at scales 0.6 and 1.0.

## Key Decisions

- Icon plus caption for all rows except space-cadet, whose face is the bracket.
- `KC_SFTENT` caption is `R⇧`, my call: it holds right Shift, and the spec keeps the `R` marker for right-hand modifiers.
- `TD(n)` caption is `TD` plus the number for n below 10 and the bare number from 10 up, so it fits at scale 0.6 (the 0.6 render truncated `TD99` and `CapW`, so the caption was shortened). Slot names stay `TD0`-style (names are out of scope).
- `PDF(n)` shows the layer name as caption via the resolver, like `TG`; `LM` caption is the modifier symbols with the `R` marker, like mod-tap.
- `0x52A0` (one-shot with no modifier) stays hex; one-shot mods `0x52A1-0x52BF` stay with the layer-key resolver.
- No code in this change is destructive.
- Captions are at most four characters; faces are icons, so the four-character rule applies to text faces only (`(` and `)`).
- `pendingCodes` loses the specials group; the coverage test then allows only the lighting codes to fall back. If #46 lands first, the rebase removes both groups and the test asserts that no fixture code falls back.
- SF Symbols are allowed for key faces; the ban on them covers the app icon only. Their availability on macOS 14 is checked in the plan (probed present on macOS 15).

## Open Questions

- Whether `lock` vs `lock.fill` and `record.circle` vs `play.circle` stay distinguishable at scale 0.6; verify on the PNG and swap the symbol if not.
- Whether `LM` should show the layer name as caption instead of the modifiers; default is modifiers, since the target layer already tints the cap.
