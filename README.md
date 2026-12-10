# Cornix Ghost

A see-through, click-through, always-on-top overlay for macOS that will show the layout of a
[Cornix LP](https://github.com/ttdua/cornix-ghost/blob/main/docs/design.md) keyboard (Vial firmware):
the active layer and the keys you hold, so no configurator window has to stay open next to your work.

**Status: cached layout view.** The ghost draws the Cornix layout and key legends from a cached Vial
layout, and you step through layers by hotkey or menu. There is no keyboard communication yet (no live keys,
no layout refresh); see [`docs/design.md`](docs/design.md) for the plan.

What works now:

- Menu-bar app with no Dock icon.
- Edit mode (drag and resize), nine screen anchors, screen choice, size presets, opacity.
- HUD mode (layer name only).
- Global hotkeys and a Shortcuts window.
- Layout and QMK v6 legends from the cached layout, transparent keys shown dimmed, per-layer colors.
- Layer stepping (next, previous, base) by hotkey or menu, and optional layer names.

## Credit

Cornix Ghost is a fork of [Voyager Ghost](https://gitlab.com/tbulva/voyager-ghost) by Tomas Bulva (MIT),
which does the same for ZSA keyboards. The overlay code comes from there; the keyboard side is replaced.

## Build and run

Requires macOS 14 or later and Swift 5.10 or later.

```sh
swift build                  # debug build, zero warnings expected
swift test                   # unit tests
./scripts/build-app.sh       # universal, ad-hoc signed build/Cornix Ghost.app
open "build/Cornix Ghost.app"
```

The ghost draws the last cached layout. Until the app can read the keyboard, seed the cache from the
captured fixtures with a debug build (release builds ignore the flag):

```sh
swift run CornixGhost --import-fixture spike/fixtures
```

Layer hotkeys (rebindable in Shortcuts): Hyper+L next layer, Hyper+K previous layer, Hyper+0 base layer.

## License

MIT. See [LICENSE](LICENSE): copyright Tomas Bulva (Voyager Ghost) and ttdua (Cornix Ghost).
