## Why

Some legends are hard to read at a glance on a 1u key at scale 0.6: modifier symbols do not say what a navigation chord does, system chords show a key plus symbols instead of the macOS function they trigger, and `Home`, `PgUp` and `PgDn` truncate (`PgU…`). Issue #43 (parent audit #22, follow-up of #35 and #42) asks for legends that read as their function, in the order familiar icon, else familiar text, else icon with a small caption.

## What Changes

**Navigation and system chords**
- From: wrapped key as face, modifier symbols as caption (`⌥←`, `⇧⌘4`, `⌘␣`, `⌃↑`, `F11`).
- To: arrow chords by rule (line arrow `Line`, Bar arrow `Word`, narrow Block arrow `Char`, wide Block arrow `Word`, right-hand modifiers the same); six system keys by exact code (magnifier, smiley, desktop, Mission Control icons; `Crop` and `Shot` viewfinders).
- Reason: the function is what the user needs to read.
- Impact: non-breaking; 13 fixture codes and F11 change.

**Text keys and macros**
- `Home` becomes a house icon; `PgUp` and `PgDn` become two lines `Pg`/`Up`, `Pg`/`Dn`; `Mn` macro keys show a generic macro icon with the index as caption.

**Fitting**
- Caption width margin from 0.96 to 0.98 so `Word` fits at scale 0.6. Bar and Block arrows are drawn in code, not SF Symbols.

Out of scope: reading macro contents to show a macro's real function (separate issue, needs Vial protocol work).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `keycode-legends`: requirements "QMK v6 keycode legends" and "Table-driven special keycode legends" change (icon-first chord legends, Home/PgUp/PgDn, macro icon). Scenarios replaced on purpose: "Composed legend for modifier-wrapped keys", "Shift with another modifier or without a shifted form", "Composed legends fit the cap" (extended), "Navigation and delete keys are text", "Macro and custom ranges not shadowed".
- `layout-view`: requirement "Legend legibility" changes (98 % width margin, code-drawn arrow icons, fixture legibility).

## Impact

- `Sources/CornixGhost/KeycodeLegends.swift` (new `KeyIcon` cases, chord rule and table, macro), `KeycodeTables.swift` (Home, PgUp, PgDn), `KeyIconSymbol.swift`, `KeyView.swift` (draw code-defined icons), `Icon.swift` (arrow shapes), `LegendFit.swift` (margin).
- Tests: `KeycodeGoldenTests`, `KeycodeLegendsTests`, `ComposedLegendFitTests`, `KeyRenderTests`, `LegendTableTests`, `LegendFitTests`.
- No new dependency, protocol or public API change.
