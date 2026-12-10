# Apply Receipt

**Change**: `vial-layout-sync`
**Iteration**: `2`
**Applied at**: `2026-12-10 00:00`
**Executor**: `subagent-driven-development` (superspec.implementer + superspec.task-reviewer, one lane at a time)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.vial-layout-sync` (branch `vial-layout-sync`; the feature checkout `cornix-ghost.feat-vial-layout-sync` holds `feat/vial-layout-sync`)
- **Worktree branch**: `vial-layout-sync`
- **Feature branch**: `feat/vial-layout-sync`
- **Base branch**: `main`

---

## Commits

- **Range**: `d0c8bc8..HEAD` (iteration 2 added `bd73c29` and `8f4673a`)
- **Count**: 13 before this receipt

---

## Tasks

- **Completed**: `13 of 13` checkboxes in tasks.md flipped to `- [x]` (5.4 done by the user on the real Cornix, see below)
- **Remaining**: none

---

## Contract deviations

All internal; none `public`.

- `ExchangeGate.run`: `run(timeout:send:accepts:)` returning reply bytes instead of generic `run<T>`; echo matching for `11`/`12` needs `accepts`. A post-timeout quarantine (`min(timeout, 250 ms)`) handles late `FE xx` replies, which have no echo.
- `VialTransportError`: extra `writeFailed(IOReturn)`.
- `VialDeviceSource`: class-bound; setting `onEvent` replays `.attached`.
- `VialClient`: `init(device:timeout:)` and `VialClient.Failure` (`definitionTooLarge`, `badLayerCount`, `badKeymapReply`).
- `VialDescriptor.id`: IORegistry entry ID string. `VialTransport` must live for the app's lifetime.
- `VialProtocol.keymapReadCommand` throws on out-of-range offset/length; `matrixSize` rejects rows/cols over 255.
- `LayoutCache`: added `saveIfChanged(_:markLastUsed:)`, `lastUsedUID()`.
- `KeyboardSession`: added `start()`, `stop()`, test hooks `settle()`/`flush()` (DEBUG). `DeviceChoice.isCornix(_:)`.
- Spec/design wording aligned during apply: last-used rule with several Cornix, status line prefix "Keyboard:", placeholder hint not shown when connected.
- `spike/fixtures/cornix-vial-definition.xz` is an `xz` stand-in, not a device capture; `spike/vial-probe.swift` now dumps the real one.

---

## Iteration 2: manual acceptance on the real Cornix (task 5.4)

Run 2026-12-10 with firmware V1.12, Entropy not running. It found two defects that the 151 unit tests could not see, both fixed on `feat/vial-layout-sync`:

- `bd73c29` **IOHIDManager was never opened**, so the manager-level input-report callback never fired and every exchange timed out. Fix: `IOHIDManagerOpen` before `IOHIDManagerActivate`. Regression test: `HardwareTransportTests` (opt-in with `CORNIX_HW=1`, skipped while Entropy runs).
- `8f4673a` **Unplug was never reported**: IOKit's removal callback reads the device's registry ID back as 0, so removing by ID matched nothing and the session stayed on "USB". Fix: `DeviceRegistry` finds the device by object identity and uses the ID recorded at attach. Tests: `DeviceRegistryTests`.

Results:

| Check | Result |
|---|---|
| USB cold start, no cache | cache written ~0.77 s after launching the app, content equals the fixture |
| Layout read over USB | 0.136 s, identical to the fixture, repeatable |
| Layout read over BLE | 2.04 s ×3, no failures, UID identical |
| Refresh with unchanged layout | cache file not rewritten |
| Footprint / CPU idle | 17–21 MB (peak 22 MB), 0.0 % |
| Unplug USB → `Keyboard: Bluetooth`, ghost stays | pass (user) |
| Replug USB → `Keyboard: USB` | pass (user) |
| Hide When Unplugged | pass (user) |
| Edit key in Entropy, quit Entropy → new layout | pass (user) |
| Entropy open → paused, quit → resumes | pass (user) |
| App start while on BLE: cache first, status ~2 s, UI responsive | read time measured; start-up behaviour by eye is pending the user's check |

## Contract deviations (iteration 2)

- `VialTransport` now owns a `DeviceRegistry<IOHIDDevice>` instead of a `[String: IOHIDDevice]`; `DeviceRegistry` is new and internal.

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| 1 | sequential | `d0c8bc8..d4c869b` | pass with notes (fixed) | n/a |
| 2 | sequential | `f63c292..b049f10` | approve with fixes (fixed) | n/a |
| 3 | sequential | `b049f10..9732782` | pass with notes (docs fixed) | n/a |
| 4 | sequential | `9732782..47c2ec3` | approve with notes (fixed) | n/a |
| 5 | sequential | `47c2ec3..5f5c08c` | approve with notes | n/a |

Whole-branch review (`d0c8bc8..29ec289`): approve with notes; two spec wording findings fixed, rest low/accepted (open-failure has no retry until the next event; menu does one `stat`).

---

## Next step

Run `/opsx-verify` again (iteration 2), then push `feat/vial-layout-sync` to update PR #9.
