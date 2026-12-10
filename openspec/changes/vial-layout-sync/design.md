## Context

`docs/design.md` fixes the units (`VialTransport`, `VialClient`, `KeyboardSession`) and the connection lifecycle; `spike/vial-probe.swift` has working byte sequences; `LayoutCache` and `VialLayout.decode(definition:keymap:uid:)` already exist. This design records only the choices this change adds to them.

## Goals / Non-Goals

**Goals:**
- Read UID, definition and keymap without unlock; keep the cache fresh; never block the main thread.
- Pure, tested byte encoding/decoding.

**Non-Goals:**
- Unlock, matrix polling, live keys, manual Pause/Resume, paused badge, lock-on-yield (later changes).

## Decisions

1. **Transport owns a dedicated serial `DispatchQueue`.** The IOKit manager and device are scheduled on that queue (`IOHIDManagerSetDispatchQueue`), so callbacks and I/O never touch the main thread and no run loop or timer is needed. Reason: matches the budget (no polling, ~0 % idle CPU).
2. **`exchange` is an `async throws` actor-style API with one request in flight**, implemented with a continuation resolved by the input-report callback or a one-shot timeout on the same queue. A second caller waits for the first. Reply matching: `11`/`12` replies echo the command (`11`, `12 hi lo n`), and the gate accepts only a report with the expected echo. `FE xx` replies are NOT echoed, so the gate accepts the first report after send; a stale one is handled by a post-timeout quarantine: after a timeout (or cancel in flight) the gate drops every report for `min(timeout, 250 ms)` and sends the next request only after that.
3. **Pure codec in `VialProtocol`** (static functions, no I/O): encode `FE 00/01/02`, `11`, `12`; parse ID/UID (UID bytes 4..<12 reversed to hex, as in the probe), definition size, block reassembly truncated to the size, LZMA decode through `Compression` (`COMPRESSION_LZMA`, 1 MiB cap), keymap chunking in 28-byte pieces. `VialClient` composes codec + transport.
4. **Transport is a protocol (`VialDevice`)** so `KeyboardSession` is tested with a fake; the IOKit class is the only untested-by-unit part and is verified by hand.
5. **`KeyboardSession` is a state machine** (`searching → identifying → connected(transport)`, plus `paused(entropy)`) that emits state and layout diffs to the main thread; the model only receives `ConnectionState` and a replaced `VialLayout`. The compare-and-replace is `==` on `VialLayout`; the cache is saved only when different (so the file date means "layout last changed").
6. **Device choice** is a pure function over candidate descriptors (product, UID when known, transport): last-used UID, then product containing "Cornix", otherwise none selected unless no Cornix exists, in which case any Vial board is shown but never cached. A Cornix becomes last used only when it is the only Cornix attached, or its UID is already the last-used UID, or none is last used yet; with several Cornix attached and a different last-used UID the first one is shown and cached under its UID without moving `last-used`.
7. **Entropy gate** behind a small `EntropyWatcher` protocol over `NSWorkspace` (running apps plus launch/terminate notifications, bundle ID `com.ergohaven.entropy`); fake in tests. Running → close device, cancel in-flight work; quit → identify again.
8. **Hide When Unplugged**: a `Settings` key (default false). Effective visibility = `ghostVisible && !(hideWhenUnplugged && state == .notConnected)`, computed by the overlay without writing `ghostVisible`.
9. **Layout date** from the cache file's modification time via a `LayoutCache` accessor.

## Risks / Trade-offs

- [Concurrent Entropy start between the check and the open] → the gate also closes the device on Entropy launch; the window is a few milliseconds and reads are idempotent.
- [BLE refresh about 2 s] → cache shows first; I/O off main; timeouts per exchange so a dead link fails the refresh, not the UI.
- [Refresh with unchanged layout leaves the date old] → accepted, documented in brainstorm.
- [Unit tests cannot cover IOKit] → thin transport, manual acceptance on the real keyboard.

## Migration Plan

None; no cache format change. Rollback is reverting the change.
