# Apply Receipt

**Change**: `vial-layout-sync`
**Iteration**: `1`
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

- **Range**: `d0c8bc8..HEAD` (code HEAD `5f5c08c`, plus docs commits up to this receipt)
- **Count**: 13 before this receipt

---

## Tasks

- **Completed**: `12 of 13` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: `5.4` (manual acceptance on the real Cornix and `footprint` check; not run by agents because Entropy handling and hardware must not be touched automatically)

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

Run `/opsx-verify`. Task 5.4 (hardware acceptance, `footprint`) needs the user's Cornix and is recorded as the one remaining box.
