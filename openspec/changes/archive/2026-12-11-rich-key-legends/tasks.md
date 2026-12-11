## 1. Legend model and tables

Blocked by: none

- [x] 1.1 Replace `Legend.text` with `Legend.Face` (`text` or `icon`), `caption`, `layerOp`, `isFallback`, and add the `KeyIcon` and `LayerOp` enums
- [x] 1.2 Audit `KeycodeTables` against the QMK v6 keycode map and extend it (mouse, locking, international, language, brightness, system keys), so no standard key falls to hex
- [x] 1.3 Add the US shifted-symbol table; apply it only for a lone left or right Shift wrapper
- [x] 1.4 Map the icon keys (modifiers, Caps Lock, Backspace, Delete, Enter, Tab, Esc, Space, arrows, Home/End/PgUp/PgDn, media, Eject, Print Screen) to `KeyIcon`
- [x] 1.5 Map layer keys to layer icon, operation and target; mod-tap to tap key with hold caption; `LT` to tap key with target; unknown to a flagged hex fallback

## 2. Per-key golden tests

Blocked by: 1, 3

- [x] 2.1 Collect the distinct keycodes of `spike/fixtures/cornix-keymap.bin`, decide the expected legend of each one by hand against the QMK v6 map, and check them in as a golden list
- [x] 2.2 Add the test that maps every fixture keycode to its golden entry and fails on a missing or unused entry and on any hex fallback
- [x] 2.3 Add focused tests for shifted symbols, modifier wrappers, icon keys, media and system keys, layer keys, mod-tap, layer-tap and the unknown fallback
- [x] 2.4 Update the existing `KeycodeLegendsTests` expectations for the new model

## 3. Resolver, layer names and key cap

Blocked by: 1

- [x] 3.1 Extend `ResolvedKey` with the face, caption and fallback flag; pass a layer-name lookup through `LayerLegends` and `LayerResolver` to fill layer-key captions
- [x] 3.2 Pass the `Settings.layerNames` lookup from `GhostModel`, so a rename changes only the keys that show that layer
- [x] 3.3 Draw the icon face, the small caption and the dimmed hex fallback in `KeyView`; keep the layer tint from `LayerPalette`
- [x] 3.4 Give `KeyIcon` a text `label`, use it in `UnlockPrompt`, and test an icon key in the prompt
- [x] 3.5 Re-resolve keys when a layer is renamed, and update `LayerResolverTests` and `GhostModelLiveTests` for the new `ResolvedKey`
- [x] 3.6 Test the caption (`Nav`, `Layer 1`), tint equals target layer, and that a rename leaves unrelated resolved keys equal

## 4. Per-key check on the real keymap

Blocked by: 2, 3

- [x] 4.1 Run `swift build` with zero warnings and `swift test` green
- [x] 4.2 Step through every layer of the real keymap, key by key, against the golden list, including the small dimmed fallback look and caption fit; record any wrong glyph or hex in the apply notes and fix it
- [x] 4.3 Check idle footprint and CPU are unchanged (`footprint <pid>`, no new timers)
