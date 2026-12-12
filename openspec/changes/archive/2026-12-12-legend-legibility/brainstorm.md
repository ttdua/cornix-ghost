## Design Summary

Issue #35 (parent audit #22): legends in `KeyView` become illegible at small scales and when dimmed.

Today (living spec `layout-view`, requirement "Layout drawing" says only "a crisp legend or icon"; no size or dimming rule is specified, so this change adds a requirement and alters no specified one):

- Text face is `0.26 * unit` with `minimumScaleFactor(0.5)`; `unit = round(34 * scale)`. At scale 0.6 the face is 5.2 pt and can shrink to 2.6 pt.
- A dimmed key draws face and caption at opacity 0.4 over a 0.7-opacity cap.
- A multi-line legend is one `Text` block, so one long line shrinks the whole block.
- The fallback hex face is `0.17 * unit` at 55 % white.

Target behaviour:

- A text legend never renders below a minimum legible size of 6 pt. When the full text does not fit at that size, a short form of the legend is shown instead of shrinking further; with no short form the text stays at 6 pt and truncates with an ellipsis rather than being clipped.
- The dimmed face is drawn at opacity 0.5 (from 0.4); the cap keeps its 0.7 fill.
- A multi-line legend sizes each line on its own, so only the longest line shrinks.
- The fallback hex face gets the same 6 pt floor.
- Unchanged: icon size (0.28 * unit), destructive border, no new timer or animation, idle budget.

Acceptance (from the issue): on every layer of `spike/fixtures/cornix-keymap.bin`, at scales 0.6 and 1.0, no legend is clipped and none renders below the floor, checked by a unit test on the computed size and by screenshot; dimmed legends on layers 3 and 4 are readable by screenshot.

## Alternatives Considered

### Alternative A: Abbreviate when it does not fit
- **Approach**: optional short form per legend; a pure function picks full text, else short form, else truncates at the floor.
- **Pros**: no information loss where a good short form exists; deterministic and unit-testable.
- **Cons**: short forms must be authored for the long legends.
- **Why not chosen**: this is the chosen approach.

### Alternative B: Clamp the font only
- **Approach**: font never below 6 pt; long text wraps or truncates.
- **Pros**: smallest diff.
- **Cons**: truncation loses meaning of names such as `Brightness Down` and `Print Screen`.
- **Why not chosen**: worse legibility for long names than A.

### Alternative C: Larger face at small scales
- **Approach**: face = `max(0.26 * unit, 6 pt)`.
- **Pros**: cheapest.
- **Cons**: crowds a roughly 20 pt cap; long legends still overflow.
- **Why not chosen**: does not solve overflow.

## Agreed Approach

Alternative A, confirmed by the user, together with: dimmed face opacity 0.5, per-line sizing for multi-line legends, and a 6 pt floor for the fallback hex face.

## Key Decisions

- Minimum legible size is 6 pt; minimum scale factor rises to 0.7 on the base size.
- Dimmed: raise face opacity to 0.5; the cap fill is unchanged.
- Multi-line legends: one line per `Text`, each sized independently.
- Fallback hex keeps its marker look (55 % white) but obeys the same floor.
- Short forms live with the legend data, so the choice is a pure function and unit-testable without rendering.

## Open Questions

- Which long legends get a short form (decided in the specs/design artifacts by measuring the fixture at scale 0.6).
