## Why

Most symbol keys on non-base layers and all media keys show the wrong or an awkward legend: `LSFT(KC_2)` prints `⇧2` instead of `@`, volume keys print `Vol+`, and layer keys print `MO(1)` with no layer name. The overlay exists to show what each key does on every layer, so wrong legends defeat its purpose. This change makes each cap show what the key sends.

## What Changes

**Legend model**
- From: `Legend` is a text string, an optional target layer and a transparency flag.
- To: `Legend` also carries a face (text or icon), an optional caption, the layer operation and a fallback flag.
- Reason: icons, layer names and hold modifiers have no place in a plain string.
- Impact: non-breaking for users; `ResolvedKey` and `KeyView` change.

**Shifted symbols and wrappers**
- From: `LSFT(KC_1)` shows `⇧1`.
- To: it shows `!`; other wrappers keep the combination (`⌘C`).

**Icons**
- Modifiers, Caps Lock, Backspace, Delete, Enter, Tab, Esc, Space, arrows, Home/End/PgUp/PgDn, media, Eject and Print Screen show an icon instead of text.

**Layer keys**
- From: `MO(1)` text.
- To: layer icon plus the layer name, tinted with the target layer colour; `LT` also shows its tap key.

**Tap-hold**
- Mod-tap shows the tap key with the hold modifier as caption.

**Unknown keycodes**
- Hex fallback shown small and dimmed; tables are extended so no standard key falls through.

## Capabilities

### New Capabilities
None.

### Modified Capabilities
- `keycode-legends`: the "QMK v6 keycode legends" requirement changes (icon faces, captions, shifted symbols, layer keys with names and tint, mod-tap caption, dimmed fallback). The "Fixture legends" requirement gains a per-keycode golden check; its two scenarios are kept except that the `MO(1)` text expectation becomes the layer icon with the layer name.

## Impact

- Code: `KeycodeLegends.swift`, `KeycodeTables.swift`, `LayerResolver.swift`, `LayerLegends.swift`, `GhostModel.swift` (pass layer names), `KeyView.swift`; tests `KeycodeLegendsTests`, `LayerResolverTests`, `GhostModelLiveTests`.
- No new dependencies, no keymap writes, no new timers. Out of scope: glow, animation, key cap redraw, display modes, live keys.
