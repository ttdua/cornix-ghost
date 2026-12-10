## 1. Vial protocol codec

Blocked by: none

- [x] 1.1 `VialProtocol`: encode `FE 00/01/02`, `11`, `12`; parse keyboard ID/UID, definition size, block reassembly
- [x] 1.2 LZMA decode via `Compression`; add `spike/fixtures/cornix-vial-definition.xz` (probe dump or `xz` stand-in); tests against it and the keymap fixture

## 2. Transport and client

Blocked by: 1

- [x] 2.1 `VialDevice` protocol and `VialTransport` (IOKit, own queue, non-exclusive, one in flight, timeout, plug/unplug, USB/BLE)
- [x] 2.2 `VialClient`: read UID, definition, keymap into a `VialLayout` over a `VialDevice`; fake-device tests

## 3. Cache date and settings

Blocked by: none

- [ ] 3.1 `LayoutCache.date(uid:)` from file modification time; save only when changed
- [ ] 3.2 `Settings.hideWhenUnplugged` (default false)

## 4. Session

Blocked by: 2, 3

- [ ] 4.1 Pure device choice function and tests
- [ ] 4.2 `EntropyWatcher` protocol with `NSWorkspace` implementation
- [ ] 4.3 `KeyboardSession` state machine: connect, cache-then-refresh, reload, Entropy gate, status; fake-based tests

## 5. App integration

Blocked by: 4

- [ ] 5.1 Wire session into `AppDelegate`/`GhostModel`: layout replacement, connection state
- [ ] 5.2 Menu: status, "Layout from <date>", Reload Layout, Hide When Unplugged; effective visibility in `OverlayController`
- [ ] 5.3 "No layout yet — connect the keyboard once" text in the ghost
- [ ] 5.4 Manual acceptance on the real Cornix (USB cold start, BLE, reload, replug, Entropy) and `footprint` check
