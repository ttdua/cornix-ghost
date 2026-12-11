## Context

`LiveKeys.enterIfUnlocked` reads `FE 05` at connect and goes live or stays cached; `LiveCoordinator.connected` calls it once per connection. `UnlockFlow` already runs `FE 06`/`FE 07`. The prompt is an `NSPanel` fed by `UnlockPromptState`. `GhostModel.liveMode` is deliberately not published so a countdown tick never re-evaluates the ghost.

## Goals / Non-Goals

**Goals:** unlock starts itself on connect; hint lives inside the ghost; lock on Entropy/pause yield unchanged; quit no longer locks.
**Non-Goals:** a setting, auto retry, re-lock on sleep, Input Monitoring, display-mode changes.

## Decisions

- **Auto start inside `enterIfUnlocked`, only from `connected()`.** When the status says locked it begins the flow instead of yielding `.cached`; recovery calls keep the old behaviour, so one automatic attempt per connection. It returns a three-way result (`live`, `unlocking`, `cached`): `mayBeUnlocked` is set only for `live`, `mode = .unlocking` for `unlocking`, so a quit right after still locks (via `mode`/`entering`) while a declined flow leaves Unlock… enabled. The flow is not auto-started while polling is suspended.
- **Spec housekeeping at archive:** the requirement keeps its title "Opt-in live mode" (renaming it is not worth a RENAMED delta); edit the Purpose line, "Failure and reset handling" and "Polling suspension" wording by hand when syncing.
- **Keep `UnlockPromptState` as the hint's only observed object**, passed to `GhostView`; the hint is a small subview observing it, so the countdown redraws that subview only, not the keyboard.
- **Hint placement:** the centre gap where `LayerBadge` sits (compact), the HUD pill text, the placeholder badge when no layout. It replaces the layer name while `isUnlocking`.
- **Quit locks only on request** (`LiveCoordinator.quitNow(lockKeyboard:)`, renamed from `lockNow`; `KeyboardSession.stopForQuit(timeout:lockKeyboard:)` takes the flag at quit time from `Settings.lockKeyboardOnQuit`, default false, menu toggle **Lock Keyboard on Quit**, no shortcut): by default it stops the session; only a quit during the unlock countdown still sends `FE 08`, so no half-finished unlock stays pending. `lockForYield` is unchanged.
- **Remove cancel end to end** (`UnlockPromptController`, `KeyboardSession.cancelUnlock`, `SessionEvent.cancelUnlock`, `LiveCoordinator.cancelUnlock`). `LiveKeys.cancelUnlock` stays internal for lock/stop, so `UnlockFlow.End.cancelled` remains.

## Risks / Trade-offs

- Ghost hidden, Mac asleep or screen locked at connect → no auto start (Unlock… is still offered).
- Quit leaves the keyboard unlocked (user decision): any program can then write the keymap and read the matrix until power-cycle → documented in README and `docs/design.md`.
- Edit mode shows its own hints; they win over the unlock hint.
