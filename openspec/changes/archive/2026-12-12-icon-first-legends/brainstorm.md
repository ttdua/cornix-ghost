## Design Summary

Issue #43 (parent audit #22, follow-up of #35 and #42). Some legends are hard to read at a glance on a 1u key at scale 0.6 and the 6 pt floor: modifier-symbol captions do not say what a navigation chord does, system chords show a key plus symbols instead of the macOS function they trigger, and `Home`, `PgUp`, `PgDn` do not fit (`PgU…`). Goal: the key reads as its function, not as its keycode.

Face priority: a familiar icon, else familiar text, else an icon with a small caption. The shortcut icons assume the macOS default shortcuts.

| Key | New legend |
|---|---|
| `Home` | house icon, no text |
| `Del`, `End` | unchanged text |
| `PgUp`, `PgDn` | two-line text `Pg`/`Up`, `Pg`/`Dn` |
| `⌘A` | unchanged: `A` with caption `⌘` |
| `⌘␣` | magnifying-glass icon only |
| `⌃⌘␣` | smiley icon only |
| `F11` | desktop icon only |
| `⌃↑` | Mission Control icon (`rectangle.3.group`) only |
| `⇧⌘4` | viewfinder icon, caption `Crop` |
| `⇧⌘5` | camera-viewfinder icon, caption `Shot` |
| `⌘←`, `⌘→` | line-arrow icon, caption `Line` |
| `⌥←`, `⌥→` | arrow plus **Bar** (plain cursor), caption `Word` |
| `⇧←`, `⇧→` | arrow plus narrow **Block** (selection), caption `Char` |
| `⇧⌥←`, `⇧⌥→` | arrow plus wide **Block**, caption `Word` |
| macro `Mn` | generic macro icon, caption `n` |

Bar and Block are drawn in code like `BluetoothGlyph`, not SF Symbols. The caption width margin widens from 0.96 to 0.98 so `Word` fits at scale 0.6.

Existing specified behaviour this change alters on purpose (`keycode-legends`, `layout-view`):
- "QMK v6 keycode legends": a modified key shows the wrapped key as face and modifier symbols as caption; the listed chords above now have their own legend instead. Delete/Home/End/PgUp/PgDn are text; `Home` becomes an icon and `PgUp`/`PgDn` two-line text. The macro legend `M0` text becomes an icon plus number.
- Scenarios "Composed legend for modifier-wrapped keys", "Composed legends fit the cap", "Navigation and delete keys are text" and the fixture golden list change accordingly.
- "Legend legibility": the width margin changes from 0.96 to 0.98.

## Alternatives Considered

### Alternative A: Exact-code table
- **Approach**: list every chord (about 16 codes) with its own face and caption, checked before the modifier-wrapper resolver.
- **Pros**: explicit, one golden entry per code.
- **Cons**: misses any variant not listed; left/right pairs repeated by hand.
- **Why not chosen**: the arrow chords form a rule-governed family; a table duplicates the rule and leaves unlisted variants on the old legend.

### Alternative B: Rules only
- **Approach**: derive every legend from the modifier combination and base key.
- **Pros**: covers right-hand modifiers and all layers automatically.
- **Cons**: the system chords (`⇧⌘4`, `⌘␣`, `⌃↑`, `F11`) are one-off exceptions; forcing them into rules makes the resolver convoluted.
- **Why not chosen**: poor fit for the exceptions.

## Agreed Approach

Alternative C, a hybrid. A rule covers the arrow chords: `⌥`+arrow gives Bar `Word`, `⇧`+arrow gives narrow Block `Char`, `⇧⌥`+arrow gives wide Block `Word`, `⌘`+arrow gives the line arrow `Line`, for left and right arrows and for left- or right-hand modifiers alike. An exact-code table covers the system chords and `F11`. Plain text and icon changes (`Home`, `PgUp`, `PgDn`, macro) are direct row changes. Each mechanism is used where it fits, and the table stays small.

## Key Decisions

- Right-hand modifier variants (`RALT`, `RSFT`, `RGUI`) get the same legend as the left-hand ones, with no `R` marker (the function is the same; confirmed by the user when the brainstorm was approved).
- Macro `M0` is `AppPrev` on the user's keyboard, but the app only reads the keymap, not the macro contents. Decision by the user: for now every macro shows a generic macro icon with its index as caption. Reading macro contents to infer the real function is out of scope and becomes a separate issue (it needs Vial protocol work).
- No hardcoding of one user's macro meaning.
- Bar and Block are code-drawn icons, added to the icon set like the Bluetooth glyph.
- Performance budget unchanged: static legends, no timers, no animation.

## Open Questions

- Exact SF Symbol names for the house, magnifying glass, smiley, desktop, viewfinder, camera viewfinder and macro icons, and whether each exists on macOS 14 (to settle in design.md).
- Whether two-line `Pg`/`Up` fits the cap height at 6 pt (to verify with the legend-fit tests in the plan).
