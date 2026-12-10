## Why

The ghost can only draw a layout that a debug fixture import put in the cache, so a real user never sees their keyboard. The keyboard already exposes its definition and keymap over raw HID without unlock (measured: 0.13 s on USB, about 1.9 s on Bluetooth), so the app can fill and refresh the cache itself.

## What Changes

- The app opens the Cornix over raw HID (USB and Bluetooth), reads its UID, definition and keymap, and builds a `VialLayout`, all off the main thread.
- On every (re)connect the cached layout for that UID shows at once; a background refresh replaces and redraws it only if it differs.
- The menu gains connection status, "Layout from <date>", **Reload Layout** and **Hide When Unplugged**; with no cache and no keyboard the ghost says "No layout yet — connect the keyboard once".
- A minimal Entropy gate: while `com.ergohaven.entropy` runs the device is not opened (status "Paused — Entropy is open"); when it quits the app reconnects and refreshes. This goes beyond the issue text because of the standing rule "never touch the keyboard while Entropy runs".

**Placeholder text**
- From: with no cached layout the ghost shows only the layer badge.
- To: it also shows "No layout yet — connect the keyboard once" when no keyboard is connected.
- Reason: the user needs to know what to do on first run.
- Impact: non-breaking.

## Capabilities

### New Capabilities
- `vial-protocol`: raw-HID transport (discovery, non-exclusive open, plug/unplug, one exchange in flight with timeout) and the Vial client (UID, definition, keymap) with pure encode/decode functions.
- `keyboard-session`: connection lifecycle, device choice, refresh-on-connect, Reload Layout, connection status and menu items, Entropy gate, Hide When Unplugged.

### Modified Capabilities
- `overlay-app-shell`: "Empty ghost with layer badge" gains the "No layout yet" text; "No ZSA-specific code" now allows the read-only Vial HID exchange; "Keyboard-dependent features deferred" now allows status, layout date, Reload Layout and Hide When Unplugged. The Purposes of `overlay-app-shell` and `vial-layout-data` ("no keyboard communication") are reworded at archive.
- `vial-layout-data`: adds a requirement for the cache's layout date (file modification time). No existing requirement changes.

## Impact

- New code under `Sources/CornixGhost/` (transport, client, session, Entropy gate); edits to `AppDelegate`, `GhostModel`/`GhostView` (placeholder text), `Settings` (one key), `LayoutCache` (date accessor).
- New tests under `Tests/CornixGhostTests/`, using `spike/fixtures/`. No new dependency; IOKit and Compression are system frameworks. No change to the cache format or to `VialLayout`'s stored fields. The keymap is never written.
