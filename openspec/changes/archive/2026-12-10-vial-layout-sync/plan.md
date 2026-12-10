# Vial Layout Sync Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Read the Cornix layout over raw HID (USB and Bluetooth) without unlock and keep the layout cache fresh, with the main thread never blocked.

**Architecture:** A pure `VialProtocol` codec, a `VialDevice` seam with an IOKit `VialTransport` on its own queue, a `VialClient` on top, and a `KeyboardSession` state machine that talks to the main thread only through connection state and replaced layouts. Entropy presence is read through a small `EntropyWatcher` seam.

**Tech Stack:** Swift 5 mode, macOS 14, IOKit.hid, Compression, Swift Testing, AppKit/SwiftUI.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `VialProtocol` | new | `enum` of static pure funcs: `keyboardIDCommand()`, `definitionSizeCommand()`, `definitionBlockCommand(_ n: UInt32)`, `layerCountCommand()`, `keymapReadCommand(offset: Int, length: Int)` → `[UInt8]` (32 B); `parseKeyboardID(_:) throws -> (version: Int, uid: String)`; `parseDefinitionSize(_:) throws -> Int`; `parseLayerCount(_:) throws -> Int` (reply byte 1); `matrixSize(definition: Data) throws -> (rows: Int, cols: Int)`; `chunks(total:size:) -> [(offset: Int, length: Int)]` (keymap chunking owner); `assembleDefinition(blocks:size:) -> [UInt8]`; `decompress(_:) throws -> Data` | no |
| `VialDevice` | new | `protocol VialDevice: Sendable { func exchange(_ report: [UInt8], timeout: Duration) async throws -> [UInt8] }` | no |
| `VialTransportError` | new | `enum: timeout, unplugged, openFailed(IOReturn), writeFailed(IOReturn)` | no |
| `VialDescriptor` | new | `struct { id: String; product: String; transport: ConnectionKind; uid: String? }` | no |
| `ConnectionKind` | new | `enum: usb, bluetooth` | no |
| `VialTransport` | new | `final class`, `VialDevice`; `init(queue:)`, `onEvent: (VialTransportEvent) -> Void` (`attached(VialDescriptor)`, `detached(id)`), `open(id) throws`, `close()` | no |
| `VialTransportEvent` | new | `enum: attached(VialDescriptor), detached(id: String)` | no |
| `SessionUpdate` | new | `enum: state(ConnectionState), layout(VialLayout)` | no |
| `ExchangeGate` | new | serial one-in-flight gate with timeout and stale-reply discard, used by `VialTransport` and `FakeVialDevice`; `init(queue:)`; `func run(timeout: Duration, send: () throws -> Void, accepts: ([UInt8]) -> Bool) async throws -> [UInt8]`; `deliver(_:)`, `failAll(_:)` on the queue; post-timeout quarantine `min(timeout, 250 ms)` | no |
| `WorkspaceEntropyWatcher` | new | `EntropyWatcher` over `NSWorkspace`, bundle `com.ergohaven.entropy` | no |
| `VialClient` | new | `struct`, `init(device: VialDevice, timeout: Duration = .milliseconds(500))`; `identify() async throws -> String` (uid), `readLayout(uid:) async throws -> VialLayout` | no |
| `ConnectionState` | new | `enum: notConnected, usb, bluetooth, pausedForEntropy` | no |
| `DeviceChoice.pick(_:lastUsed:)` | new | `([VialDescriptor], lastUsed: String?) -> VialDescriptor?` | no |
| `VialDeviceSource` | new | `protocol: AnyObject { var onEvent: ((VialTransportEvent) -> Void)? { get set }; func open(id: String) throws -> VialDevice; func close() }`; `VialTransport` conforms | no |
| `EntropyWatcher` | new | `protocol { var isRunning: Bool { get }; var onChange: ((Bool) -> Void)? { get set } }` | no |
| `KeyboardSession` | new | `final class`; `init(devices: VialDeviceSource, cache: LayoutCache, entropy: EntropyWatcher, deliver: @escaping @MainActor (SessionUpdate) -> Void)`; `reload()`; `SessionUpdate`: `.state(ConnectionState)`, `.layout(VialLayout)` | no |
| `LayoutCache.date(uid:)` | new | `func date(uid: String) -> Date?` | no |
| `Settings.hideWhenUnplugged` | new | `@Published var Bool`, UserDefaults key `hideWhenUnplugged`, default `false` | no |

### Contract deviations (internal)

Found in Task 2 and folded into the rows above: `ExchangeGate.run` takes an `accepts` matcher and returns the reply bytes (echo matching for `11`/`12` needs it); `VialTransportError.writeFailed` for a failed `IOHIDDeviceSetReport`; `VialDeviceSource` is class-bound so `onEvent` is settable (setting it replays `.attached` for present devices); `VialClient` takes a per-exchange timeout. `VialDescriptor.id` is the IORegistry entry ID. `VialTransport` lives for the app's lifetime.

Found in Task 3: `LayoutCache.saveIfChanged(_:) throws -> Bool` (saves only an absent or different layout; never rewrites an unchanged layout file; repairs `last-used` when it points elsewhere).

---

## Task 1: Vial protocol codec — implements 1

**Covers:** 1.1, 1.2
**Difficulty:** Normal
**Blocked by:** none

Files: create `Sources/CornixGhost/VialProtocol.swift`, `Tests/CornixGhostTests/VialProtocolTests.swift`, `spike/fixtures/cornix-vial-definition.xz`; modify `spike/vial-probe.swift` (also write the raw compressed bytes to `/tmp/cornix-vial-definition.xz`).

Fixture source: no compressed capture exists in `spike/fixtures/`. If the Cornix is attached, run the updated probe (read-only) and copy the dump; otherwise compress the JSON with `xz -k` and note in the test that it is a stand-in. Apple's decoder already handles the keyboard's xz stream in the probe, so both are accepted; the real dump is preferred. The decode test compares parsed JSON objects (not bytes) to the JSON fixture.

- [ ] **Step 0:** Obtain the compressed fixture as described above.
- [ ] **Step 1:** Write failing tests, including layer count and matrix size parsing, chunking of 1120 bytes by 28: block-258 and keymap-read encoding, UID parse (version 6, `ea4c379db209bcb9`), short reply throws, definition round trip (reassemble 32-byte blocks → decompress → equals `cornix-vial-definition.json` semantically), garbage throws.
- [ ] **Step 2:** `swift test --filter VialProtocolTests` fails (type missing).
- [ ] **Step 3:** Implement `VialProtocol` as in Contracts; `decompress` uses `compression_decode_buffer` with `COMPRESSION_LZMA`, 1 MiB cap, n == 0 → throw.
- [ ] **Step 4:** Tests pass; `swift build` has zero warnings.
- [ ] **Step 5:** Commit `feat: Vial protocol codec`.

---

## Task 2: Transport and client — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Hard
**Blocked by:** Task 1

Files: create `Sources/CornixGhost/ExchangeGate.swift`, `Sources/CornixGhost/VialTransport.swift`, `Sources/CornixGhost/VialClient.swift`, `Tests/CornixGhostTests/FakeVialDevice.swift`, `Tests/CornixGhostTests/VialClientTests.swift`.

- [ ] **Step 1:** Write `FakeVialDevice` (serves the fixtures, records sent reports, can time out on request N, enforces one in flight) and failing `VialClientTests`: fixture keymap equals decoded `[layer][row][col]`, every sent report starts with an allowed command, one timed-out chunk throws with no partial layout.
- [ ] **Step 2:** Implement `VialClient` (identify, size, blocks, layer count `11`, chunks of 28 via `12`, `VialLayout.decode`). Tests pass.
- [ ] **Step 3:** Implement `VialTransport`: `IOHIDManager` matching `0xFF60/0x61`, `IOHIDManagerSetDispatchQueue` on its own serial queue, open device with `kIOHIDOptionsTypeNone`, report callback on that queue, `exchange` with a continuation plus a timeout `DispatchSourceTimer` on the same queue, a FIFO waiter list for one-in-flight, attach/detach events, transport from `kIOHIDTransportKey` ("USB" → usb, otherwise bluetooth). No main-thread use.
- [ ] **Step 4:** Add a test of the one-in-flight/timeout logic by extracting it into a small serial gate type used by both transport and fake, covering "second exchange waits" and "timeout then next works".
- [ ] **Step 5:** `swift build` zero warnings, `swift test` passes; commit `feat: Vial transport and client`.

---

## Task 3: Cache date and settings — implements 3

**Covers:** 3.1, 3.2
**Difficulty:** Easy
**Blocked by:** none

Files: modify `Sources/CornixGhost/LayoutCache.swift`, `Sources/CornixGhost/Settings.swift`, `Tests/CornixGhostTests/LayoutCacheTests.swift`.

- [ ] **Step 1:** Failing tests: `date(uid:)` within 1 s of save, nil when absent; settings default false and persists.
- [ ] **Step 2:** Add `date(uid:)` using `contentsModificationDateKey` (nil for invalid UID); add the `Settings` key with default `false`.
- [ ] **Step 3:** Tests pass; commit `feat: layout date and hide-when-unplugged setting`.

---

## Task 4: Session — implements 4

**Covers:** 4.1, 4.2, 4.3
**Difficulty:** Hard
**Blocked by:** Task 2, Task 3

Files: create `Sources/CornixGhost/DeviceChoice.swift`, `Sources/CornixGhost/EntropyWatcher.swift`, `Sources/CornixGhost/KeyboardSession.swift`, `Tests/CornixGhostTests/FakeEntropyWatcher.swift`, `Tests/CornixGhostTests/FakeDeviceSource.swift`, `Tests/CornixGhostTests/DeviceChoiceTests.swift`, `Tests/CornixGhostTests/KeyboardSessionTests.swift`.

- [ ] **Step 1:** Failing `DeviceChoiceTests` (last used wins, Cornix preferred, other board only); implement `DeviceChoice.pick`.
- [ ] **Step 2:** `EntropyWatcher` protocol and `WorkspaceEntropyWatcher` (`NSWorkspace.shared.runningApplications` for bundle `com.ergohaven.entropy`; `didLaunchApplicationNotification`/`didTerminateApplicationNotification`), plus a fake.
- [ ] **Step 3:** Failing `KeyboardSessionTests` with fake devices/cache/entropy: cache shown first then no rewrite when unchanged; changed layout saved and delivered; read failure keeps layout; cold start; reload forces read; Entropy at launch opens nothing; Entropy launch closes device; Entropy quit refreshes; non-Cornix board not saved as last used.
- [ ] **Step 4:** Implement `KeyboardSession` on a serial queue/actor; deliver only `.state` and `.layout` to the main actor; no timers.
- [ ] **Step 5:** All tests pass, zero warnings; commit `feat: keyboard session`.

---

## Task 5: App integration — implements 5

**Covers:** 5.1, 5.2, 5.3, 5.4
**Difficulty:** Normal
**Blocked by:** Task 4

Files: create `Sources/CornixGhost/LayoutDateFormatter.swift`, `Tests/CornixGhostTests/LayoutDateFormatterTests.swift`; modify `Sources/CornixGhost/AppDelegate.swift`, `Sources/CornixGhost/GhostModel.swift`, `Sources/CornixGhost/GhostView.swift`, `Sources/CornixGhost/OverlayController.swift`; add tests in `Tests/CornixGhostTests/GhostModelTests.swift`.

- [ ] **Step 1:** Failing tests: model `connection` property; effective visibility function (`ghostVisible && !(hide && notConnected)`, paused stays visible); placeholder text shown only with no layout and not connected.
- [ ] **Step 2:** Add `LayoutDateFormatter` and `GhostModel.connection`; replace `loadCachedLayout` with starting the session (cache first from the session's deliver); `AppDelegate` menu: status line, "Layout from <date>" (`date(uid:)`), Reload Layout (disabled unless usb/bluetooth), Hide When Unplugged toggle.
- [ ] **Step 3:** `OverlayController` applies effective visibility from `settings.$ghostVisible`, `settings.$hideWhenUnplugged` and `model.$connection` without writing `ghostVisible`; `GhostView` draws the "No layout yet — connect the keyboard once" text.
- [ ] **Step 4:** `swift build` (zero warnings), `swift test`, `./scripts/build-app.sh`.
- [ ] **Step 5:** Manual acceptance on the real Cornix per the issue (USB cold start well under 1 s, BLE cache then ~2 s refresh with no beachball, edit then Reload Layout, replug status, Entropy pause/resume) and `footprint <pid>` under 30 MiB; record results in `apply.md`.
- [ ] **Step 6:** Commit `feat: wire Vial layout sync into the app`.

---

## Scenario → test

- One request at a time → `ExchangeGateTests.secondWaits`
- Timeout → `ExchangeGateTests.timeoutThenNext`
- Unplug → `VialClientTests.unplugFailsPending` (a fake device failing a pending exchange; the transport's unplug event is checked by hand)
- Main thread free → `ExchangeGateTests.runsOffMain` (gate callbacks never on main) plus manual BLE refresh without beachball
- Stale reply discarded → `ExchangeGateTests.staleReplyDiscarded`
- Discovery filter and transport → manual with USB and BLE (IOKit, not unit-testable); descriptor mapping `VialTransportTests.transportMapping`
- Definition block → `VialProtocolTests.definitionBlockEncoding`
- Keymap read → `VialProtocolTests.keymapReadEncoding`
- Cornix UID → `VialProtocolTests.parsesCornixUID`
- Short reply → `VialProtocolTests.shortReplyThrows`
- Captured definition → `VialProtocolTests.definitionRoundTrip`
- Corrupt data → `VialProtocolTests.garbageThrows`
- Fixture keymap → `VialClientTests.fixtureKeymap` (expected values: layer 0 `(0,1)`=`0x0014`, `(3,4)`=`0x5221` and a byte-for-byte rebuild from `cornix-keymap.bin`, not only `VialLayout.decode`)
- Failed chunk → `VialClientTests.failedChunkNoPartial`
- Command set → `VialClientTests.onlyReadCommands`
- Last used wins / Cornix preferred / Other board only → `DeviceChoiceTests`, `KeyboardSessionTests.otherBoardNotSaved`
- Several Cornix keep last used → `KeyboardSessionTests.severalCornixKeepLastUsed`, `LayoutCacheTests.saveWithoutMarkingKeepsLastUsed`
- Cache then refresh → `KeyboardSessionTests.cacheThenNoRewrite`
- Changed layout → `KeyboardSessionTests.changedLayoutSaved`
- Read fails → `KeyboardSessionTests.readFailureKeepsLayout`
- Cold start without cache → `KeyboardSessionTests.coldStart`
- Reload shows an edit → `KeyboardSessionTests.reloadForces`
- Disabled when not connected / when paused → `GhostModelTests.reloadDisabledWhenNotConnected`, `reloadDisabledWhenPaused`
- Read fails without cache → `KeyboardSessionTests.readFailureNoCache`
- Manually hidden stays hidden → `GhostModelTests.effectiveVisibilityManualHide`
- Status follows plug events → `KeyboardSessionTests.statusFollowsPlug`
- Layout date → `LayoutCacheTests.dateOfStoredLayout`, `LayoutDateFormatterTests` (pure formatter of "Layout from <date>")
- Entropy running at launch / launches while connected / quits → `KeyboardSessionTests.entropyAtLaunch`, `entropyLaunchWhileConnected`, `entropyQuitRefreshes`
- Hidden when unplugged / Paused stays visible / Toggle off → `GhostModelTests.effectiveVisibility*`
- Responsive during refresh → manual BLE acceptance
- Idle → `KeyboardSessionTests.idleNoTraffic` (no exchanges after connect settles) plus manual `footprint`/CPU check
- First launch → `GhostModelTests.placeholderTextNoKeyboard` (text shown, badge reads Layer 0)
- Keyboard connected without cache → `GhostModelTests.placeholderTextHiddenWhenConnected`
- Source grep → rg run by hand; No network or HID → manual idle check with no keyboard
- No device UI → manual menu inspection
- Click-through / Menu-bar icon → unchanged, manual
- Date of stored layout / No file → `LayoutCacheTests`
