## Why

Legends on key caps become unreadable at small overlay scales and when dimmed: at scale 0.6 the text face is 5.2 pt and can shrink to 2.6 pt, dimmed legends sit at 0.4 opacity on layers 3 and 4, and one long line in a multi-line legend shrinks the whole block. Issue #35 asks for a legibility floor so every legend of the fixture stays readable at the supported scales.

## What Changes

**Legend text size**
- From: face is `0.26 * unit` with `minimumScaleFactor(0.5)`; the fallback hex face is `0.17 * unit`.
- To: face text never renders below 6 pt; when the text does not fit at that size, a short form is shown, else the text truncates with an ellipsis at 6 pt.
- Reason: sub-6 pt text is illegible. Impact: non-breaking, visual only.

**Dimmed legends**
- From: face and caption at opacity 0.4.
- To: opacity 0.5; cap fill unchanged.

**Multi-line legends**
- From: one `Text` block sized as a whole.
- To: each line sized on its own.

## Capabilities

### New Capabilities

### Modified Capabilities
- `layout-view`: adds a legend legibility requirement (size floor, dimmed opacity, per-line sizing) to the key drawing; "Layout drawing" itself is not changed.

## Impact

`Sources/CornixGhost/KeyView.swift` (face drawing), a new pure fitting helper and short-form table, tests in `Tests/CornixGhostTests`, and the `layout-view` delta spec. No new dependency, timer or animation.
