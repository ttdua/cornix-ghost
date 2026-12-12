## Context

`KeyView` draws a text face at `0.26 * unit` with `minimumScaleFactor(0.5)`, caption at `0.15 * unit`, and wraps face and caption in one VStack at opacity 0.4 when dimmed. Fitting happens inside SwiftUI, so the rendered size is not testable. `unit = round(34 * scale)`; scales come from the menu (0.6 to 1.0 and above).

## Goals / Non-Goals

**Goals:**
- Face text, fallback hex and caption never render below a 6 pt floor.
- The rendered size is a pure, unit-testable value.
- Dimmed face and caption at 0.5; per-line sizing for multi-line text.

**Non-Goals:**
- Changing icon size, the cap, borders, or the legend data model (`Legend`, `ResolvedKey`).
- Any timer, animation, or layout-affecting setting.

## Decisions

- **`LegendFit` pure helper** (new file `LegendFit.swift`): given text, available width and base size, returns the text to show and the font size. Order: full text at base size; shrink down to `lowest = max(6, 0.7 * base)`; else the short form (same procedure); else the full text at `lowest` truncated with an ellipsis. Replaces `minimumScaleFactor`, so the size is known without rendering. Width is measured with `NSFont` (rounded, medium) via `NSString.size`; SwiftUI draws with `.lineLimit(1)` and `.truncationMode(.tail)` as a safety net.
- **Base size** becomes `max(0.26 * unit, 6)` (fallback hex `max(0.17 * unit, 6)`), so the floor holds without shrinking at scale 0.6.
- **Short forms live in a separate table** (`LegendAbbreviations`, full text to short text) rather than a new `Legend` field, so `Legend`, `ResolvedKey` and view equality are untouched. Entries are chosen by measuring the fixture at scale 0.6. Alternative rejected: a field on `Legend` (touches the resolver and every constructor for a drawing-only concern).
- **Per-line sizing**: split text on `\n`, fit each line independently, stack the lines in a VStack with zero spacing.
- **Dimmed opacity**: the 0.4 constant becomes 0.5 for face and caption; cap fill 0.7 stays.
- **Caption** (`0.15 * unit`, 4.5 pt at 1.0) obeys the same 6 pt floor via the same helper.

## Risks / Trade-offs

- [Floor makes the face wider than the cap on long text at scale 0.6] → short form, then ellipsis; never clipped.
- [`NSFont` measurement differs slightly from SwiftUI's] → fit with a 4 % width margin; the screenshot check covers it.
- [Floor raises text height; two-line plus caption may exceed key height] → unit test on the fixture asserts the stacked heights fit; the fixture keys do not combine them.
