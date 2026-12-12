## Context

`LegendTable` (from #45) holds `Row(range, make)` entries and `KeycodeLegends.special` consults it for codes in `Range.special` (`0x7000-0x7FFF`). The layer-key resolver owns `0x5200-0x52DF` (layer ops and one-shot mods); layer-tap owns `0x4000-0x4FFF`. `LayerResolver` replaces the caption of any key with a layer operation other than `MO` by the target layer's name. Icons are `KeyIcon` cases drawn from SF Symbols by `KeyIconSymbol`.

## Goals / Non-Goals

**Goals:** table rows for the 22 specials and the `TD`, `PDF`, `LM` families, with the legends agreed in `brainstorm.md`; an empty specials group in `pendingCodes`.

**Non-Goals:** lighting rows (#46), names of tap-dance and macro slots, Bluetooth keys, any change to one-shot mods or to the 137 fixture goldens.

## Decisions

- **Gate widening.** `Range.special` becomes `0x5000-0x7FFF`. Every code from `0x0000` to `0x4FFF` and `0x5200-0x52DF` is claimed by an earlier case, so only codes no earlier resolver wants reach the table; a code in `0x5300-0x56FF` has no row and stays hex. Chosen over three small ranges because the table already returns nil for unclaimed codes, and one range keeps the guard readable.
- **Generated rows.** `TD`, `PDF` and `LM` are one row each with a builder that derives the operand from the code (`code - base`; `PDF` layer is `code - 0x52E0`; `LM` layer is `(code - 0x5000) >> 5`, mods the low 5 bits). No per-code rows.
- **`LayerOp.lm`.** `LM` carries `layerOp = .lm` and `targetLayer`, so the cap takes the layer tint like `LT`. `PDF` reuses `.df`, so its caption is the layer name from the resolver, like `DF`. `LayerResolver` excludes `.lm` from the "caption is the layer name" rule so the modifier caption survives.
- **Icons.** 14 new `KeyIcon` cases (`debug`, `make`, `autoShift`, `combo`, `record`, `stopCircle`, `playCircle`, `capsWord`, `repeatKey`, `layerLock`, `keyLock`, `tapDance`, `pin`, `layerMods`) with SF Symbols `ladybug`, `hammer`, `textformat.size`, `square.on.square`, `record.circle`, `stop.circle`, `play.circle`, `textformat.abc`, `repeat`, `lock`, `lock.fill`, `hand.tap`, `pin`, `square.stack.3d.up`. All were introduced in SF Symbols 4 or earlier, so they exist on macOS 13 and later; a test asserts that each resolves with `NSImage(systemSymbolName:)`.
- **Reuse of existing helpers.** `LM` captions use `KeycodeTables.modifiers`, as mod-tap does; the Esc and Enter faces reuse `.escape` and `.enter`.
- **Text limits.** Captions and text faces are at most four characters, except an `LM` caption with right-hand modifiers (`R⇧⌃⌥⌘` is five); the fit test checks the width budget for it instead of the count.

## Risks / Trade-offs

- [Similar icons (`lock` / `lock.fill`, the three circle icons) blur at scale 0.6] → render the PNG at 0.6 and 1.0 and swap the symbol if two keys cannot be told apart; the caption already separates them.
- [Widening the gate lets a future row in `0x5300-0x56FF` shadow nothing today but overlap later] → a test asserts that table rows do not overlap each other or the ranges of the earlier resolvers.
- [An `LM` key's modifier caption differs from the `LT` rule (layer name)] → the layer is visible through the cap tint; revisit if users ask for the name.
- [An `LM` caption of three or more modifier glyphs truncates at scale 0.6, and `R⇧⌃⌥⌘` also at 1.0, in the real render path (measured over all 32 modifier values; one modifier never truncates)] → accepted, as for the existing multi-modifier legends; shortening the caption does not help because `⇧⌃⌥⌘` truncates too. Revisit with a smaller font or a symbol form in a later change.
- [`LM` with no modifier bit] → layered icon with no caption (the layer tint still tells the target).
- [`Make` (`0x7C14`) is flagged truncated by the `LegendFit` measurement at scale 0.6 and whole at 1.0, while the rendered 0.6 image shows it whole] → accepted as borderline and pinned by a narrow guard test; the caption stays `Make` because the user asked for readable names. Shorten it if a real keyboard render truncates it.
