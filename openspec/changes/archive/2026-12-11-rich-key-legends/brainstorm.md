## Design Summary

Issue ttdua/cornix-ghost#13. Every key cap shows what the key **sends**, with icons for modifier, editing, navigation, media and system keys, and layer keys tinted with the target layer's colour and labelled with its name.

The real keymap (`spike/fixtures/cornix-keymap.bin`, ~130 distinct keycodes) shows the gaps today:

- Shifted symbols (`0x021F` = `LSFT(KC_2)`) print `⇧2`, not `@`. Same for `~ ! # $ % ^ & * ( ) _ + { } | : " < > ? `.
- Combined arrows (`0x0850`) print `⌘←` as text. That stays right but the lone arrow, Backspace, Enter and the like are plain glyph characters.
- `0x00D3` (mouse button 3) and other keys outside the tables fall to hex. Media keys print `Vol+`, `Play` and so on.
- Layer keys print `MO(1)`; layer-tap and mod-tap show the tap key but give no hint of the hold action.

Specified behaviour touched (`openspec/specs/keycode-legends`): "QMK v6 keycode legends". This change **alters** it: the legend gains an icon face and a caption, shifted keys show the shifted character, `MO/TG/TO/DF/OSL/TT/LT` show a layer icon plus layer name (no longer `MO(1)`), mod-tap gains a hold caption, and unknown keycodes are flagged as a dimmed fallback. "Fixture legends" scenarios stay true in meaning; `MO(1)` text assertions are replaced.

What a key looks like after the change:

| Key | Face | Caption | Tint |
|---|---|---|---|
| `Q`, `;` | text | none | none |
| `LSFT(KC_2)` | text `@` | none | none |
| `LGUI(C)` | text `⌘C` | none | none |
| Shift, Ctrl, Alt, Cmd, Caps, Backspace, Delete, Enter, Tab, Esc, Space, arrows, Home/End/PgUp/PgDn, media, Eject, PrtSc | icon | none | none |
| `MO(1)` etc. | layer icon | layer name | target layer colour |
| `LT(2,A)` | text `A` | layer name | target layer colour |
| `LCTL_T(A)` | text `A` | hold modifier (`⌃`) | none |
| Unknown | hex text | none | none, small and dimmed |

## Alternatives Considered

### Alternative A: Keep `Legend.text: String`, encode icons as Unicode glyphs
- **Approach**: Extend the string tables with more symbols (`⏯`, `🔊`).
- **Pros**: Smallest diff.
- **Cons**: Emoji-range glyphs render inconsistently and ignore the key's text styling; no place for a caption, so layer name and hold modifier have no home; tests cannot tell an icon from text.
- **Why not chosen**: Cannot carry caption or fallback flag, which the issue requires.

### Alternative B: `Legend` with a `Face` enum (`text` or `icon`) plus an optional caption
- **Approach**: Pure data model; the view maps an icon id to an SF Symbol or a drawn shape.
- **Pros**: Testable without UI; caption, tint and fallback flag are plain fields; icons are consistent.
- **Cons**: Touches `ResolvedKey`, `KeyView` and existing tests.
- **Why not chosen**: Chosen.

### Alternative C: Resolve everything in the view
- **Approach**: Legend stays text; `KeyView` decides icons from the raw keycode.
- **Pros**: No model change.
- **Cons**: Logic in an untested view; duplicates keycode decoding.
- **Why not chosen**: Breaks the data-first split the current spec relies on.

## Agreed Approach

Alternative B. `KeycodeLegends` stays a pure function from keycode (plus custom keycodes) to `Legend`. `Legend` gains a `face` (`text` or `icon`), an optional `caption`, the layer-key operation, and an `isFallback` flag. Layer names are not known to `KeycodeLegends`; the resolver receives the layer-name lookup from the settings and fills the caption, so the legend keeps only the target layer. In-app glyphs use SF Symbols; the SF Symbols ban applies to the app icon only.

## Key Decisions

- Shifted symbols use the US ANSI layout, and only when shift is the sole modifier (left or right) and the key has a shifted form. Any other combination keeps the modifier-plus-key form.
- Icons replace text only for single keys. Combinations stay as text (`⌘←`, `⌃↑`).
- Layer keys use one icon per operation (MO, TG, TO, DF, OSL, TT) with the layer name as caption. `LT` shows its tap key with the layer name as caption. The operation is kept as data so tests can tell them apart.
- Layer name falls back to `Layer N` as the app already does. The tint comes from `LayerPalette` for the target layer.
- Mod-tap: tap key as the face, hold modifier symbols as the caption. One-shot mod stays a modifier icon.
- Keys outside the tables show hex, small and dimmed. The tables are extended (mouse keys, locking keys, international and language keys) so no standard key falls through.
- Acceptance is a golden list of every distinct keycode in the fixture keymap checked into the tests, plus focused tests for each key family.

## Open Questions

- None blocking. Drawn shapes versus SF Symbols for individual icons is decided during implementation; SF Symbols are the default.
