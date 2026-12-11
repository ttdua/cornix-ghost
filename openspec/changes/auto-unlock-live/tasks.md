## 1. Auto start on connect

Blocked by: none

- [ ] 1.1 `LiveKeys.enterIfUnlocked` starts the unlock flow when the status says locked, not suspended (connect only), returning `live` / `unlocking` / `cached`; add `recoverIfUnlocked` (old behaviour) for recovery
- [ ] 1.2 `LiveCoordinator.connected` sets `mayBeUnlocked` only for `live` and `mode = .unlocking` for `unlocking`, so a quit still locks and a declined flow re-enables Unlock…
- [ ] 1.3 Remove user cancel: `KeyboardSession.cancelUnlock`, `SessionEvent.cancelUnlock`, `LiveCoordinator.cancelUnlock`

## 2. Hint in the ghost

Blocked by: none

- [ ] 2.1 Unlock hint view in the centre gap, HUD pill and placeholder badge, driven by `UnlockPromptState`
- [ ] 2.2 Delete `UnlockPromptController.swift`; wire `AppDelegate`, `OverlayController`, `GhostView` and `HUDView` to the state

## 3. Docs and verification

Blocked by: 1, 2

- [ ] 3.1 Confirm `README.md` ("Live keys and unlock" section, status line) and `docs/design.md` match the shipped behaviour (README is already drafted on the branch); `swift build` zero warnings, `swift test`
