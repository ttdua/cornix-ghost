# Cornix Ghost

A see-through, click-through, always-on-top overlay for macOS that will show the layout of a
[Cornix LP](https://github.com/ttdua/cornix-ghost/blob/main/docs/design.md) keyboard (Vial firmware):
the active layer and the keys you hold, so no configurator window has to stay open next to your work.

**Status: cached layout view, opt-in live keys.** The ghost draws the Cornix layout and key legends from a
Vial layout cached per keyboard, refreshed from the keyboard over USB or Bluetooth, and you step through layers by
hotkey or menu. Live key highlighting is opt-in: choose **Unlock…** in the menu (or its hotkey) and hold the
unlock keys shown in the prompt; held keys then light up. The app never asks for unlock by itself, and locks the
keyboard again when it quits or steps aside for Entropy. See [`docs/design.md`](docs/design.md) for the plan.

What works now:

- Menu-bar app with no Dock icon.
- Edit mode (drag and resize), nine screen anchors, screen choice, size presets, opacity.
- HUD mode (layer name only).
- Global hotkeys and a Shortcuts window.
- Layout and QMK v6 legends from the cached layout, transparent keys shown dimmed, per-layer colors.
- Layer stepping (next, previous) when not live, Reset Layer by hotkey or menu, and optional layer names.
- Live keys (opt-in): Unlock… from the menu or a hotkey; held keys light up and the ghost follows layer keys (MO, TG, TO, DF, OSL, LT and TT) while live. Held keys keep their legend from the layer they were pressed on. Polling pauses while the ghost is hidden, the Mac sleeps or the screen is locked.

Known blind spots (the tracker sees only the key presses it is polled for):

- Layers changed by macros, combos or tri-layer: the ghost does not follow them.
- Taps shorter than one poll (about 31 ms over Bluetooth) may be missed. LT uses the default 200 ms tapping term.

When the ghost shows the wrong layer, choose **Reset Layer** (menu or hotkey) to clear the tracked layers and show layer 0.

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

Layer hotkeys (rebindable in Shortcuts): Hyper+L next layer, Hyper+K previous layer, Hyper+0 Reset Layer.

## License

MIT. See [LICENSE](LICENSE): copyright Tomas Bulva (Voyager Ghost) and ttdua (Cornix Ghost).
