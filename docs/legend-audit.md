# Key legend audit (#22)

Audit of how the ghost renders key legends on the real Cornix keymap, with the decision per category and the
follow-up change that delivered it.

- **Source:** `spike/fixtures/cornix-keymap.bin`, 10 layers, 137 distinct keycodes (`KeycodeGoldenTests.golden`).
- **Sizes:** scale 0.6 (unit 20 pt) and 1.0 (unit 34 pt).
- **Screenshots:** `CORNIX_DUMP_KEYS=1 CORNIX_DUMP_LAYERS=all swift test --filter dumpComposedLayers` writes
  all layers at both scales to `/tmp/composed-legends`. A sample is kept in `docs/legend-audit/`.
- **Per-key table:** `CORNIX_DUMP_LEGENDS=1 swift test --filter dumpLegendTable`.

## Decisions per category

| Category | Before (#13) | Decision | After | Change |
|---|---|---|---|---|
| Modifier + key (`⌘A`, `⇧→`, …) | one shrinking string, `⌘A` | composed glyph: key face, modifier caption | `A` / `⌘` | #30 (#42) |
| Navigation chords (`⌘←`, `⌥←`, `⇧←`, `⇧⌥←`) | `⌘←`, `⌥←` text | drawn icon + word caption | line arrow `Line`; bar `Word`; block `Char` / `Word` | #43 |
| System chords (`⌘␣`, `⌃⌘␣`, `⇧⌘4`, `⇧⌘5`, `⌃↑`, `F11`) | `⌘␣`, `⇧⌘4` text | icon (macOS default shortcut) | magnifier, smiley, `Crop`, `Shot`, Mission Control, desktop | #43 |
| Shifted symbols (`!`, `{`, …) | symbol | keep text | unchanged | — |
| Bluetooth slots `BT0`-`BT2` | `BT0` text | drawn Bluetooth glyph + profile colour (green, red, blue) | glyph on coloured cap | #32 |
| `Clear BT`, `Clear Peer` | two-line text | glyph / `Peer` + `✕`, red outline | destructive outline | #32, #33 |
| `Switch Output` | `Switch\nOutput` | short text | `USB` / `BLE` | #32 |
| `Power`, `Btn3`, mouse moves | `Power`, `Btn3` | icon (+ number caption) | power icon; mouse `3` | #32 |
| Macro `M0` | `M0` | icon + index caption | `wand.and.stars` / `0` | #43 |
| `Home` | `arrow.up.left` | familiar icon | house | #34, #43 |
| `End`, `Del` | icon / text | keep text | `End`, `Del` | #34 |
| `PgUp`, `PgDn` | `chevron.*.2` | two-line text | `Pg` / `Up`, `Pg` / `Dn` | #34, #43 |
| Layer keys `MO` | stacked-layers icon | blank tinted cap (tint names the layer) | unchanged since #15 | — |
| Layer keys `TG` `TO` `DF` `OSL` `TT` `LM` `PDF` | five near-identical icons | text + `L<n>` caption | `TG` / `L2` | #34, #47 |
| Letters, digits, `F1`-`F12`, punctuation | text | keep text; check size only | unchanged | #35 |
| Unknown codes | hex at 5.8 pt | keep hex marker, floor 6 pt | `0x7E40` | #35, #31 |

## Readability (#35)

- Minimum legible size `LegendFit.floor = 6 pt`; shrink stops at `0.7 × base`, then the text is truncated
  rather than shrunk further. Width margin 0.98 (#43).
- Two-line faces and captions are fitted per line.
- Dimmed (transparent fall-through) faces at opacity 0.5 on a 0.7 cap.
- `KeyRenderTests.fixtureLegibility` checks every key on every layer at both scales: no legend under 6 pt, none
  truncated.

## Findings from this pass

All layers checked at both scales (`swift test`: 610 tests pass; screenshots reviewed).

1. **Dimmed Bluetooth slots lose their colour.** On layer 4, `BT0`-`BT2` fall through from layer 3 and draw
   three identical grey Bluetooth glyphs (`KeyView.capTint` drops the badge when dimmed), so the slots cannot be
   told apart. See `docs/legend-audit/layer4-0.6.png`. Proposed: keep a dimmed profile colour (cap tint at
   reduced opacity, or a small coloured dot). Follow-up issue to open.
2. No other legend is clipped, below the floor or a hex fallback on any layer.

## Follow-up changes

| Issue | Scope | State |
|---|---|---|
| #30 | Composed legend for modifier combinations | done |
| #32 | Bluetooth glyph, profile colours, power and mouse icons | done |
| #33 | Static red outline for destructive keys | done |
| #34 | Text for PgUp, PgDn, Home, End and non-MO layer ops | done |
| #35 | Legibility floor and dimmed style | done |
| #31, #46, #47 | Data-driven keycode table covering all Entropy keycodes | done |
| #43 | Icon-first legends for chords and navigation keys | done |
| new | Dimmed Bluetooth slots keep their profile colour (finding 1) | to open |
