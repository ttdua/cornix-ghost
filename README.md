# Cornix Ghost

A see-through, click-through, always-on-top overlay for macOS that will show the layout of a
[Cornix LP](https://github.com/ttdua/cornix-ghost/blob/main/docs/design.md) keyboard (Vial firmware):
the active layer and the keys you hold, so no configurator window has to stay open next to your work.

**Status: app skeleton.** The menu-bar app and the overlay work, but the ghost is empty: it shows only a
layer badge ("Layer 0"). There is no keyboard communication, layout drawing or key legends yet; see
[`docs/design.md`](docs/design.md) for the plan.

What works now:

- Menu-bar app with no Dock icon.
- Edit mode (drag and resize), nine screen anchors, screen choice, size presets, opacity.
- HUD mode (layer name only).
- Global hotkeys and a Shortcuts window.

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
