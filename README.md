# Cornix Ghost

A see-through, click-through, always-on-top overlay for macOS that will show the layout of a
[Cornix LP](https://github.com/ttdua/cornix-ghost/blob/main/docs/design.md) keyboard (Vial firmware):
the active layer and the keys you hold, so no configurator window has to stay open next to your work.

<p align="center">
  <img src="docs/media/demo.gif" alt="Cornix Ghost lighting up keys while typing, then following the Fn, symbol and navigation layers" width="720" />
</p>

**Status: cached layout view, live keys after one unlock hold.** The ghost draws the Cornix layout and key
legends from a Vial layout cached per keyboard, refreshed from the keyboard over USB or Bluetooth. Live key
highlighting needs the keyboard unlocked: the app starts the unlock itself when the keyboard connects, and you hold
the keys the ghost shows (for example **A + S**) once. See [Live keys and unlock](#live-keys-and-unlock) and
[`docs/design.md`](docs/design.md) for the plan.

What works now:

- Menu-bar app with no Dock icon.
- Edit mode (drag and resize), nine screen anchors, screen choice, size presets, opacity.
- Five display modes: Full Layout, Only Off the Base Layer, Light Show, Light Show + Off-Base Layers (default) and HUD (layer name only). No panel background; the ghost fades to 10 % while the pointer hovers over it.
- Display settings: *Show base layer ghost* (Light Show modes).
- Global hotkeys and a Shortcuts window.
- Layout and QMK v6 legends from the cached layout, transparent keys shown dimmed, per-layer colors.
- Layer stepping (next, previous) when not live, Reset Layer by hotkey or menu, and optional layer names.
- Live keys: the app unlocks the keyboard when it connects (Unlock… in the menu or a hotkey retries); held keys light up and the ghost follows layer keys (MO, TG, TO, DF, OSL, LT and TT) while live. Held keys keep their legend from the layer they were pressed on. Polling pauses while the ghost is hidden, the Mac sleeps or the screen is locked.

## First run and the menu

On the first launch the app shows a short welcome card once. **Get Started** or Esc closes it and the app
remembers that. Reopen it any time from **About Cornix Ghost** → **Show Welcome**; this does not change the
remembered state.

The menu-bar item (Cornix Ghost, with no Dock icon) is grouped by function:

- **Show Ghost** and **Reset Layer** at the top, with the connection and layout status lines above them.
- **Display**: the five display modes and *Show base layer ghost*.
- **Layers**: Next Layer, Previous Layer and Layer Names….
- **Position**: Edit Position…, Move to Pointer, the anchor grid, Screen and Reset Position.
- **Appearance**: Opacity, Size, Ripples and Colour Mode.
- **Keyboard**: Reload Layout, Pause or Resume, Hide When Unplugged, Live keys and Lock Keyboard on Quit.
- **Shortcuts…** lists and changes the keyboard shortcuts.
- **Launch at Login** starts the app when you log in. It is shown only when the app runs from a `.app` bundle.
- **Check for Updates…** opens the [Releases](https://github.com/ttdua/cornix-ghost/releases) page in your browser.
  The app makes no network request itself and does not check in the background.
- **About Cornix Ghost** shows the version, the project link, the licence notices and a Show Welcome button.
- **Quit Cornix Ghost**.

## Live keys and unlock

**What you do:** hold the unlock keys shown in the ghost, once per power cycle of the keyboard (not once per app launch). Nothing else is
needed, and no macOS permission is requested.

**Why the hold is needed.** Vial firmware keeps a keyboard *locked* by default and, while it is locked, answers
every key-state request with zeros. This is a deliberate firmware protection against a program silently logging
what you type, and it cannot be switched off from the computer. Unlocking asks for a physical action on the
keyboard (holding the unlock keys for a few seconds), which a program cannot fake. Entropy has the same limit: its
Matrix Tester and Layout Indicator ask for the same unlock.

**What the app does.**

- When the keyboard connects (USB or Bluetooth) and Entropy is not running, the app starts the unlock itself and
  shows "Hold A + S" with a countdown in the ghost, in place of the layer name. It closes by itself when the
  keyboard reports unlocked.
- The unlock does not start while the ghost is hidden, the Mac is asleep or the screen is locked; **Unlock…** starts
  it later.
- If you ignore it, or the unlock fails, the ghost stays in cached mode quietly. Choose **Unlock…** in the menu to
  try again.
- The app never writes to the keyboard's keymap. By default the keyboard **stays unlocked when you quit the app**, so
  the next launch goes live at once, with no hold, until you unplug the keyboard or switch it off. The app locks it
  when it steps aside for Entropy. Sleep and screen lock do not lock it either.
- **Lock Keyboard on Quit** (menu toggle, off by default): turn it on if you prefer the keyboard locked every time you
  quit. The next launch then asks for the unlock hold again.
- **Trade-off of the default:** while the keyboard stays unlocked, any program on your Mac that talks to it can also
  change its keymap or macros, and can read key presses (the keylogger protection Vial's lock provides is off). Turn on
  Lock Keyboard on Quit, or unplug or power-cycle the keyboard, to lock it again.

**Not possible without firmware changes:** reading held keys or the active layer from a locked keyboard. Custom
firmware that reports the layer over raw HID would avoid the unlock, but it replaces the Cornix firmware and is out
of scope here. Reading keys through macOS Input Monitoring cannot see layer holds (`MO`).

Known blind spots (the tracker sees only the key presses it is polled for):

- Layers changed by macros, combos or tri-layer: the ghost does not follow them.
- Taps shorter than one poll (about 31 ms over Bluetooth) may be missed. LT uses the default 200 ms tapping term.

When the ghost shows the wrong layer, choose **Reset Layer** (menu or hotkey) to clear the tracked layers and show layer 0.

## Credit

Cornix Ghost is a fork of [Voyager Ghost](https://gitlab.com/tbulva/voyager-ghost) by Tomas Bulva (MIT),
which does the same for ZSA keyboards. The overlay code comes from there; the keyboard side is replaced.

## Install

Download `cornix-ghost-<tag>-macos-arm64.zip` or `.dmg` from the
[Releases](https://github.com/ttdua/cornix-ghost/releases) page and move **Cornix Ghost.app** to `/Applications`. The build runs on Apple silicon Macs only.

The build is ad-hoc signed and not notarized, so macOS Gatekeeper blocks the first launch. Either:

- right-click the app in `/Applications`, choose **Open**, then confirm; or
- remove the quarantine attribute:

  ```sh
  xattr -dr com.apple.quarantine "/Applications/Cornix Ghost.app"
  ```

Verify a download by putting the asset and its `.sha256` file in the same folder:

```sh
shasum -a 256 -c cornix-ghost-<tag>-macos-arm64.zip.sha256
```

Homebrew cask (usable only once the repository is public and a tap exists):

```ruby
cask "cornix-ghost" do
  version "0.1.0"
  sha256 "<sha256 of the zip>"

  url "https://github.com/ttdua/cornix-ghost/releases/download/v#{version}/cornix-ghost-v#{version}-macos-arm64.zip"
  name "Cornix Ghost"
  homepage "https://github.com/ttdua/cornix-ghost"

  app "Cornix Ghost.app"
end
```

## Build and run

Requires macOS 14 or later and Swift 5.10 or later.

```sh
swift build                  # debug build, zero warnings expected
swift test                   # unit tests
./scripts/build-app.sh       # arm64-only, ad-hoc signed build/Cornix Ghost.app
open "build/Cornix Ghost.app"
```

CI runs `swift build` with warnings as errors and `swift test`; releases come from `v*` tags, see
[docs/releasing.md](docs/releasing.md).

The ghost draws the last cached layout. Until the app can read the keyboard, seed the cache from the
captured fixtures with a debug build (release builds ignore the flag):

```sh
swift run CornixGhost --import-fixture spike/fixtures
```

Layer hotkeys (rebindable in Shortcuts): Hyper+L next layer, Hyper+K previous layer, Hyper+0 Reset Layer.

## License

MIT. See [LICENSE](LICENSE): copyright Tomas Bulva (Voyager Ghost) and ttdua (Cornix Ghost).
