# Cornix Ghost — design

Status: draft for review · Date: 2026-12-10 · Platform: macOS only

## Intent

A see-through, click-through, always-on-top overlay of the **Cornix LP** keyboard layout, for the
"still learning my layers" phase: it shows the active layer and lights up held keys, so no configurator
window has to stay open next to the work. It is a port of
[Voyager Ghost](https://gitlab.com/tbulva/voyager-ghost) (MIT, Swift/AppKit/SwiftUI), which does the same for
ZSA keyboards over ZSA's Oryx protocol. Cornix runs stock **Vial-QMK** firmware, so the whole data side is
replaced; the overlay side is reused.

The user configures the keyboard with **Entropy** (`com.ergohaven.entropy`, a Vial configurator), uses USB at
the desk and Bluetooth when away.

## Goals

- Show the Cornix layout (physical shape from the keyboard's own Vial definition) with key legends for the
  active layer; transparent keys show the layer below dimmed.
- **Two modes.** *Live* (keyboard unlocked): light up held keys and infer the active layer from layer keys
  (see *Layer inference*). *Cached* (keyboard locked, the default): show the cached layout without live
  keys; the user steps through layers by hotkey/menu. Going live starts itself on connect.
- Work over **USB and Bluetooth**, live on both when unlocked.
- Cache the layout per keyboard; show the cache instantly, refresh it from the keyboard in the background.
- **Never compete with Entropy**: while Entropy runs, the overlay does not touch the keyboard.
- Keep Voyager Ghost's overlay features: ghost/edit mode, nine-anchor placement, per-screen pinning with
  fallback, size presets, five display modes (Full Layout, Only Off the Base Layer, Light Show, Light Show + Off-Base Layers, HUD) with no panel background and a hover fade to 10 %, hotkeys + Shortcuts window, hide when unplugged,
  menu-bar app with no Dock icon.

## Non-goals

- Editing the keymap (Entropy does that).
- Windows/Linux (Voyager's `cross/` Rust port is not carried over).
- Combos, macros content, encoder rotation display, RGB/LED colors (Cornix has no per-key RGB), trackball /
  Navigator widgets, Oryx/Keymapp integration, the update-check Worker, the landing site.
- Firmware changes. Reporting the true layer state would need custom firmware; out of scope.

## Anti-goals

- Interfering with Entropy (corrupted reads/writes, stolen unlock) — worse than showing nothing.
- Leaving the keyboard unlocked after a crash is accepted; leaving it unlocked after a normal quit is the *default
  trade-off* of change 8 (see *Lock on exit*): the user prefers launching straight into live keys, and can turn on
  **Lock Keyboard on Quit**.
- Needing Input Monitoring / Accessibility permission for the core feature.
- Stutter or background cost: an always-on overlay that shows up in Activity Monitor or makes typing feel
  laggy has failed, however correct it is.

## Performance budget

Applies to every change; the last change verifies it on the real keyboard (`footprint`, Activity Monitor).

- Idle (cached mode, or live with no keys moving): **under 30 MiB** physical footprint, **~0 % CPU**.
- HID traffic (open, exchange, polling) runs off the main thread; the main thread only receives diffs
  (layer changed, key set changed, connection state changed).
- A key press or release redraws only the affected key views, never the whole keyboard; per-key state is
  observed per key, not through one model that invalidates every key view.
- No timer, `TimelineView` or animation runs when nothing changes; animations start on an event and stop
  when they settle.
- Polling stops entirely while the ghost is hidden, the Mac sleeps or the screen is locked.

## Constraints and spike findings

Measured on the user's Cornix (firmware V1.12, Vial protocol 6, VIA protocol 9, UID `ea4c379db209bcb9`,
VID `0xE118` PID `0x0001`) with the throwaway probe `spike/vial-probe.swift`:

| | USB | Bluetooth LE |
|---|---|---|
| Raw HID interface (usage page `0xFF60`, usage `0x61`, 32-byte reports) visible to IOKit | yes | yes, same UID |
| Definition (752 B xz) + keymap (10 layers × 8×7 × 2 B) read | 0.13 s | ~1.9 s |
| Matrix poll (`02 03`) round trip | 2.2 ms | 31.5 ms |
| Failures | 0 | 0 |

- **Matrix state is all zeros while locked.** Live keys need Vial unlock: start `FE 06`, poll `FE 07`
  while the user holds the unlock keys (reported by `FE 05`; here (1,1)+(1,2) = `A`+`S`), lock `FE 08`.
  Over Bluetooth the countdown can bounce (2→1→2) if the hold wavers.
- The definition is xz/LZMA; Apple's `Compression` (`COMPRESSION_LZMA`) decodes it, no dependency.
- The definition carries the physical layout as KLE JSON (positions, rotations `r/rx/ry`, encoder entries
  marked `e`) and Cornix custom keycodes (`BT0`…`CLR_PEER`, i.e. `QK_KB_0`…`QK_KB_7` = `0x7E00`…`0x7E07`).
- Matrix 8×7: rows 0–3 left half, 4–7 right half. Keycodes are QMK **v6** numbering (Vial protocol ≥ 6),
  e.g. `0x5221` = `MO(1)`.
- Opening the device is non-exclusive; the probe worked while Entropy held it (idle). Vial is strictly
  request/response and every reply goes to every reader, so concurrent traffic could cross replies — hence
  the "yield to Entropy" rule rather than coexisting.
- Cornix Studio (Ponkan230) solves a similar problem but is **GPL-2.0**; use it for protocol facts only,
  copy no code. Voyager Ghost is MIT: keep its copyright notice next to ours.

## Approaches (decided)

- **A. Fork Voyager Ghost's Swift app, replace the data side** — *chosen*. Native, dependency-free, ~60 % of
  the code (overlay, placement, HUD, hotkeys, menu) is reused as-is and already polished.
- B. Fork the Rust `cross/` port and add macOS — rejected: no macOS overlay backend exists; the hardest part
  would be written from scratch, for cross-platform reach the user doesn't need.
- C. New Tauri app — rejected: reuses nothing, the click-through overlay is still custom, a webview is heavy
  for an always-on app.
- D. Rust + GPUI / gpui-kit — rejected: Hello World settles at ~56 MiB vs ~15–18 MiB for AppKit/SwiftUI
  (LegendApp framework-benchmarks, M4); click-through always-on-top overlay, status item and global
  hotkeys are not in its API (objc2 + extra crates); reuses none of Voyager Ghost; pre-1.0 API churn. Its
  rendering edge doesn't matter for ~50 keys.

## Design

### Keep, replace, drop (relative to Voyager Ghost)

| Keep (rename only) | Replace | Drop |
|---|---|---|
| `OverlayController`, `Placement`, `AnchorGridView`, `HUDView`, `Hotkey`, `ShortcutsWindow`, `Settings` (minus Oryx/Navigator keys), `Icon`, `Log`, `GhostView` (minus combos/trackball/LED tint) | `OryxHID` → `VialHID`; `LayoutStore` → `LayoutCache`; `OryxModels` → `VialLayout`; `Geometry` → KLE-built geometry; `KeyLabels` → QMK v6 keycode legends; layer logic in `GhostModel` → `LayerTracker` | `KeymappAPI`, `Trackball`, `EffectsViews` trackball/trackpad parts, `UpdateChecker` + `worker/`, `site/`, `cross/`, combos layer, `DiskImageArt` (until there is a DMG) |

### Units

- **`VialTransport`** — IOKit raw-HID device: find by usage page/usage (match any Vial device, prefer
  product "Cornix"), open non-exclusively, `exchange(_ command) async throws -> [UInt8]` with a timeout,
  one request in flight, reply accepted only if it matches the request (echoed command bytes where Vial
  echoes them; otherwise first reply after send). Reports transport (USB/BLE) and plug/unplug.
- **`VialClient`** — protocol on top of the transport: keyboard ID/UID, definition (size + 32-byte blocks,
  LZMA decode, JSON), layer count, keymap buffer (28-byte chunks), unlock status/start/poll, lock, matrix
  state. Pure byte encoding/decoding lives in testable functions.
- **`VialLayout`** — decoded model: UID, name, firmware label, rows/cols, keymap `[layer][row][col]` of
  `UInt16`, custom keycodes, KLE keys. `Codable` for the cache.
- **`KLEGeometry`** — KLE JSON → keys with x/y/w/h/rotation and matrix row/col; ignores encoder entries
  (`e`) and layout-option variants other than option 0. Feeds the existing `GhostView` drawing.
- **`KeycodeLegends`** — QMK v6 keycode → short legend (basic, modified `LGUI(x)` etc., `MO/TG/TO/TT/OSL/LT/
  DF`, mod-tap, one-shot mods, `KC_TRNS`/`KC_NO`, media/system, `QK_MACRO_n`, `QK_KB_n` via the definition's
  `customKeycodes` short names). Unknown → hex.
- **`LayerTracker`** — pure state machine, input = matrix diffs + keymap, output = active layer stack.
- **`LayoutCache`** — `~/Library/Application Support/CornixGhost/layouts/<uid>.json`, plus "last used UID".
- **`KeyboardSession`** — orchestrates: connection state, Entropy gate, unlock flow, polling loop, refresh.

### Connection lifecycle

```
searching ─device found─▶ identifying ─UID─▶ (show cache for UID if any)
   ▲                                          │ refresh layout in background
   │ unplug                                   ▼
   └─ locked at connect ─starts unlock itself, user holds A+S─▶ live (polling)
                  └─ declined / failed ─▶ cached (quiet); Unlock… retries
yielded  ◀── Entropy launches (from any state; close device, stop polling)
yielded ──Entropy quits──▶ identifying (re-read layout: it may have changed)
```

- **Entropy gate:** the user quits Entropy with ⌘Q when done, so process presence is the signal.
  `NSWorkspace` running apps + launch/terminate notifications, bundle ID
  `com.ergohaven.entropy`. While it runs: device closed, no HID traffic at all, ghost shows the cached
  layout for the last UID with a "Paused — Entropy is open" status (menu + small badge). A manual
  **Pause/Resume** menu item does the same for any other configurator (Vial desktop, vial.rocks).
- **Connect check.** On connect the app checks `FE 05`. Already unlocked (e.g. unlocked earlier and the keyboard
  stayed powered) → go live silently. Locked → *Auto unlock* below. Any status failure → cached mode quietly; the
  menu shows "Live keys: off — Unlock…". If the keyboard locks mid-session (matrix replies stop or status says
  locked), drop back to cached mode silently.
- **Entropy research (behaviour only, GPL-3.0, no code copied; `src/ui/matrix_tester.rs`,
  `layout_indicator_window.rs`, `vial_hid_task.rs`, read 2026-12-11).** Entropy has no way to read key state
  on a locked keyboard. Its matrix tester and Layout Indicator both bail out while the board is locked and open
  its unlock dialog instead (matrix tester: once per session, re-checked at an interval; indicator: it refuses to
  turn on until unlocked and then defers). Its unlock is the same `FE 05` status → `FE 06` start → `FE 07` poll
  as ours, and it polls the matrix (`02 03`) only once unlocked. So one hold of the unlock keys per power cycle is
  the floor. Why (vial-qmk `quantum/via.c`): the matrix request (`02 03`) is skipped unless `vial_unlocked`, and
  Vial's security notes call it a keylogger that stays disabled even under `VIAL_INSECURE`; VIA/Vial have no command
  that reports the active layer. Other Cornix tools (CornixShow) take the same route: matrix poll after unlock, layer
  inferred from the keymap. Only custom firmware that broadcasts the layer over raw HID avoids the unlock (out of
  scope: no firmware changes). "Auto unlock" means the app starts the flow itself, the user still holds the keys once.
- **Auto unlock (change 8).** Unlock is no longer opt-in. On connect, locked and not paused → the session starts
  the flow itself (`FE 05` → `FE 06` → `FE 07`), unless polling is suspended (ghost hidden, Mac asleep, screen
  locked). No window: while the keyboard waits for the hold, the ghost shows "Hold A + S" and the countdown in place
  of the layer name (centre gap, HUD pill, or the placeholder badge), edit hints win, and the layer name returns
  when the flow ends. There is no cancel. Declined or failed → cached mode, menu keeps "Live keys: off — Unlock…"
  to retry, and the app does not auto-retry until the next connect.
  Entropy yield locks as before; quit, sleep and screen lock do not (a normal quit leaves it unlocked on purpose).
- **Layout refresh does not need unlock**: definition and keymap reads work locked, so every connect
  refreshes the cache whether live or not.
- **Cached-mode layer view:** shows layer 0; hotkeys/menu step to the next/previous layer or back to 0, so
  the user can still look a layer up without unlocking.
- **Lock on exit (changed in change 8):** send `FE 08` when yielding to Entropy, when quitting in the middle of an
  unlock countdown, and on a normal quit only if the menu toggle **Lock Keyboard on Quit** is on (default off). With
  it off a normal quit leaves the keyboard unlocked, so the next launch finds it unlocked and goes live with no hold;
  the user then holds the unlock keys once per power cycle. Cost of the default, accepted by the user: while unlocked,
  other programs can also write the keymap and read the matrix. Not on sleep or hide either.
- **Device choice (builder's call):** follow the last-used UID; if another Vial board is attached, ignore it
  unless the Cornix is absent, then show it read-only in the menu. A half that drops over BLE just reports
  no presses for its keys; no special handling.
- **Polling pauses (builder's call)** while the ghost is hidden (toggled off, or unplugged-hide), while the
  Mac sleeps or the screen is locked; the keyboard stays unlocked, so it resumes live without the user.
- **Polling:** one request in flight, back-to-back, capped at 60 Hz on USB (no need for 450 Hz), as fast as
  replies come on Bluetooth (~32 Hz). Only diffs reach the model.
- **Refresh:** on every (re)connect, read definition + keymap in the background, compare with the cache,
  replace and redraw only if different. Menu **Reload Layout** forces it. With no cache and no readable
  keyboard, show "No layout yet — connect the keyboard once".

### Layer inference (`LayerTracker`)

Firmware does not report layers, so the overlay mirrors QMK's rules from the keys it sees:

- Base/default layer 0 (`DF(n)` changes it). Active layer = highest layer in the state.
- A key's action is resolved **at press time** from the active stack, falling through `KC_TRNS`; its
  release undoes what its press did (as QMK does), so a held `MO` keeps its legend.
- `MO(n)`: on while held. `LT(n,kc)`: layer on while held past `TAPPING_TERM` (default 200 ms, value not
  read from the keyboard in v1) or when another key is pressed while it is held; a tap is no layer change.
  `TG(n)`: toggle on press. `TO(n)`: clear to base + n. `OSL(n)`: on until the next non-modifier key
  releases. `TT(n)`: momentary while held; toggles after 5 taps (QMK default `TAPPING_TOGGLE`).
- The user's current keymap only uses `MO(1)`…`MO(4)` on the thumb keys (no `LT`, `TT`, mod-taps), so v1
  implements `MO/TG/TO/DF/OSL` fully and `LT/TT` with the defaults above; reading the real tapping term via
  Vial QMK settings is deferred until someone needs it.
- Known blind spots: layers changed by macros, combos, tri-layer or other firmware code; taps shorter than
  one poll (≈31 ms on BLE). Menu **Reset Layer** and a hotkey clear back to base.

### Rendering

`GhostView` keeps its look (keycaps with no panel behind them, layer badge in the centre gap). Changes: geometry
comes from `KLEGeometry` (rotated thumb keys drawn rotated); key colors come from a per-layer palette
instead of Oryx LED colors; layer-switch keys take the color of their target layer; transparent keys show
the lower layer's legend dimmed. Layer names default to "Layer n" with optional user names in Settings.

### App identity

Toolchain kept from Voyager: Swift 5 language mode, macOS 14 minimum, SwiftPM, full Xcode for `swift test`.
Name **Cornix Ghost**, bundle ID `dev.ttdua.cornix-ghost`, public repo `github.com/ttdua/cornix-ghost`; menu-bar icon redrawn
from Voyager's ghost (no SF Symbols in the app icon). Local build script makes an ad-hoc signed arm64-only
`.app`; Developer ID signing, notarization, DMG and Homebrew come later.

### CI runner image policy

The required path (`ci.yml` build/test and every `release.yml` job) is pinned to `macos-15`, so a green `main` or a release tag
cannot turn red from silent Xcode/Swift drift. `canary.yml` runs weekly (and on demand) on `macos-latest`; it is not part of
`ci-ok`, so it only warns. Bump the pin on purpose once the canary has been green on the newer image for a while, or when GitHub
deprecates the pinned one.

## Testing

- Unit (XCTest, no hardware): Vial byte encoding/decoding, LZMA decode of a captured definition, keymap
  buffer → `[layer][row][col]`, matrix bitmap decode, KLE → geometry (fixture: the user's definition),
  keycode legends, `LayerTracker` scenarios (MO hold, LT tap vs hold, TG, TO, OSL, TT, transparent fall
  through, press-time resolution), cache round trip, Entropy gate state transitions with a fake workspace.
- Fixtures captured from the user's keyboard: `spike/fixtures/cornix-vial-definition.json`, `spike/fixtures/cornix-keymap.bin`.
- E2E on the real Cornix, by hand: USB cold start (no cache) → the hint "Hold A + S" appears in the ghost → hold once → keys +
  layers; replug; Bluetooth
  start from cache; Entropy launch → overlay pauses and the device is released; Entropy quit → layout
  refresh; quit app → keyboard still unlocked (`FE 05` says unlocked) and relaunch goes live with no hold.

## Left to the builder

- Repo layout and target names; how much of Voyager's git history to keep (fresh repo is fine, keep the
  MIT notice).
- Exact poll pacing, timeouts and retry counts; reply-matching details per command.
- Visual details of the unlock hint and the paused badge.
- Whether to keep `DocsRenderer` for README media (recommended, adapted to Cornix).
