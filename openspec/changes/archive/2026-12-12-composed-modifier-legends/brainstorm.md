## Design Summary

Issue #30 (parent audit #22). Modifier-wrapped keys (`LCTL(KC_A)` style) render today as one text string (`⌘A`, `⇧⌘4`) on a 1-unit cap. The string shrinks toward `minimumScaleFactor(0.5)`, is hard to scan, and mixes modifier glyphs and key at one weight. The real keymap (`spike/fixtures/cornix-keymap.bin`) has these 14 distinct modifier-wrapped codes (the issue counts 16): `0x0804`, `0x082C`, `0x084F`, `0x0850`, `0x092C`, `0x0A21`, `0x0A22`, `0x044F`, `0x0450`, `0x024F`, `0x0250`, `0x064F`, `0x0650`, `0x0152` (layer 3 shows dimmed copies through transparent keys).

Composed legend: the **key is the face**, the **modifier symbols are the caption**.

| Code | Face | Caption |
|---|---|---|
| `0x0804` | `A` | `⌘` |
| `0x082C` | space icon | `⌘` |
| `0x084F` / `0x0850` | `→` / `←` icon | `⌘` |
| `0x092C` | space icon | `⌃⌘` |
| `0x0A21` / `0x0A22` | `4` / `5` | `⇧⌘` |
| `0x044F` / `0x0450` | `→` / `←` icon | `⌥` |
| `0x024F` / `0x0250` | `→` / `←` icon | `⇧` |
| `0x064F` / `0x0650` | `→` / `←` icon | `⇧⌥` |
| `0x0152` | `↑` icon | `⌃` |

The face of the key follows the same rule as an unwrapped key (icon if the key has one, else text), the same `face(_:)` already used by mod-tap and layer-tap. The caption is the existing modifier-symbol string (`KeycodeTables.modifiers`), so the right-hand marker `R` keeps working (`RSFT(KC_A)` gets caption `R⇧`). A lone Shift on a key that has a shifted symbol still shows that symbol (`!`, `{`) with no caption.

Scope: `KeycodeLegends.modified(_:)` only, plus golden and unit tests and the delta spec. `KeyView` already draws a caption under the face, so no view change is expected. Verification at scales 0.6 and 1.0 for layers 2 and 4 of the fixture, by a unit check of the text width against the cap and a screenshot.

Living spec touched: `openspec/specs/keycode-legends`, requirement "QMK v6 keycode legends". It currently says modified keys show modifier symbols and the key, and the scenarios "Basic and modified keys" (`LGUI(C)` → `⌘C`) and "Shift with another modifier or without a shifted form" (`⇧⌘4`, `⇧←`) assert the single-string form. This change **alters** that behaviour on purpose; those two scenarios are replaced. The shifted-symbol scenario is unchanged. `layout-view` is not affected.

## Alternatives Considered

### Alternative A: Face = key, caption = modifier symbols
- **Approach**: Change `modified(_:)` to return the key's face (text or icon) and the modifier symbols as caption.
- **Pros**: One-line change of shape; reuses `face(_:)` and the caption row already drawn by `KeyView` for mod-tap and layer-tap; key stays large and readable; consistent with mod-tap.
- **Cons**: Caption row costs vertical space (`0.15 * unit`), so the face has slightly less room than a lone key.
- **Why not chosen**: this is the chosen approach.

### Alternative B: Two-line text face (modifiers over key)
- **Approach**: Keep a text face, put modifier symbols and key on two lines.
- **Pros**: No new legend shape.
- **Cons**: Cannot use icons for arrows and space; both lines scale by the same rule; still one weight; larger text block to shrink.
- **Why not chosen**: does not fix the scan problem or reuse the icons.

### Alternative C: Smaller or bolder single string
- **Approach**: Tune font size or weight for composed strings in `KeyView`.
- **Pros**: Tiny diff.
- **Cons**: Treats the symptom; view needs to know the legend is composed; still hits the scale floor for `⇧⌥→`.
- **Why not chosen**: fails the acceptance of never reaching the minimum scale factor.

## Agreed Approach

Alternative A. It matches the design rules agreed in #22 (icon when obvious, caption for modifiers), reuses existing resolver paths, and keeps all logic in one function.

## Key Decisions

- Caption is the modifier string from `KeycodeTables.modifiers`, in its existing fixed order (`⇧⌃⌥⌘`), including the `R` prefix for right-hand modifiers.
- Face comes from `face(key)`: icon for arrows and space, text otherwise.
- Lone Shift with a shifted symbol: unchanged (symbol face, no caption).
- A wrapped key with no face (unknown base key) still falls back to hex.
- Mod-tap, layer-tap and one-shot keep their current shapes.
- Scale check is a unit test of the face and caption lengths plus a screenshot of layers 2 and 4; no change to font sizes unless the check fails.

## Open Questions

- None blocking. If the caption of the widest case in the fixture (`⇧⌥`, `⇧⌘`) shrinks below the 0.5 floor at scale 0.6, widen the check into a design change; expected not to happen (2 glyphs at `0.15 * unit`).
