## Why

The ghost today is either a full panel or a layer-name HUD, with a glass background that is always drawn. Issue #16 asks for the Voyager Ghost display modes and, above all, a mode where the base layer stays hidden, typing lights keys up and a held layer key fades that layer in. The panel chrome and a pointer that cannot see through the overlay are also in the way of daily use.

## What Changes

**Display modes**
- From: `DisplayMode` is `panel` or `hud`; default `panel`.
- To: Full Layout, Only Off the Base Layer, Light Show, Light Show + Off-Base Layers (default), HUD. Stored `panel` migrates to Full Layout, stored `hud` is kept.
- Reason: issue #16; the user wants the base layer hidden by default.
- Impact: non-breaking; existing users keep their choice.

**Settings**
- New `Show base layer ghost` (default off, Light Show modes). No dimming setting; keys lit by a press or a ripple on a hidden base draw their legend.

**Panel chrome**
- From: keys sit on a glass panel with a border.
- To: only the key caps are drawn, laid out as the keyboard is.
- Reason: user request; background and border are redundant.
- Impact: non-breaking, visual.

**Hover fade**
- From: the overlay keeps its opacity under the pointer.
- To: everything the overlay draws drops to opacity 0.1 while the pointer is over it, except in edit mode.
- Reason: user request; keep the area under the overlay usable and visible.
- Impact: adds one event-driven pointer monitor, amending the idle budget wording.

Out of scope (issue): key cap look and glow (change 9), legends (change 7), CI.

## Capabilities

### New Capabilities
- `display-modes`: the five modes, their visibility rules, the layer ghost, the two settings, the layer fade and HUD placement.

### Modified Capabilities
- `overlay-app-shell`: Overlay controls (mode picker replaces the HUD toggle), Empty ghost (no background or border), Idle performance budget (event-driven pointer monitor allowed), Keyboard-dependent features deferred (`Show base layer ghost` allowed); new Hover fade requirement.
- `live-keys`: adds a requirement that press effects draw in every display mode, even with the key caps hidden; no existing requirement changes.

## Impact

Code: `Settings.swift`, `GhostView.swift`, `HUDView.swift`, `OverlayController.swift`, `GhostModel.swift`, `EffectsViews.swift` (glass panel removed), `KeyView.swift`, `ShortcutActions.swift`, `Hotkey.swift`, `AppDelegate.swift`, plus new pure files and tests. No new dependencies, no keyboard writes, no schema change; a stored setting value is migrated in place.
