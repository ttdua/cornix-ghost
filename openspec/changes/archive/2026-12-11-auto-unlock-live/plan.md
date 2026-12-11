# Auto unlock on connect Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** A locked keyboard unlocks itself on connect, with the "Hold A + S" hint shown inside the ghost instead of a panel.

**Architecture:** `LiveKeys.enterIfUnlocked` starts the existing `UnlockFlow` when status says locked; `LiveCoordinator` tracks the owed lock. `UnlockPromptState` keeps feeding a small hint subview in `GhostView`/`HUDView`; the prompt panel and user cancel are removed.

**Tech Stack:** Swift 5, SwiftUI/AppKit, Swift Testing, fake Vial device.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `LiveKeys.enterIfUnlocked()` | modified | `func enterIfUnlocked() async -> EntryResult` where `enum EntryResult { case live, unlocking, cached }`; starts the flow only when status is locked and polling is not suspended | no |
| `LiveKeys.recoverIfUnlocked()` | new | like the old `enterIfUnlocked` (never starts a flow); used by recovery in `LiveCoordinator.recover` | no |
| `KeyboardSession.cancelUnlock()`, `SessionEvent.cancelUnlock`, `LiveCoordinator.cancelUnlock()` | removed | — | no |
| `UnlockHintView` | new | `struct UnlockHintView: View { @ObservedObject var state: UnlockPromptState; let layout: () -> VialLayout?; let fontSize: CGFloat }` renders `UnlockPrompt.text` + countdown | no |
| `GhostView.init(model:settings:unlock:)` | modified | adds `unlock: UnlockPromptState` | no |

---

## Task 1: Auto start on connect — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Hard
**Blocked by:** none

Files: modify `Sources/CornixGhost/LiveKeys.swift`, `LiveCoordinator.swift`, `SessionCore.swift`, `KeyboardSession.swift`, `AppDelegate.swift` (drop the `cancel:` wiring only when Task 2 lands; keep a compile-safe build by removing the cancel closure here and leaving the controller to Task 2); tests `Tests/CornixGhostTests/LiveKeysTests.swift`, `LiveCoordinatorTests.swift`, `KeyboardSessionTests.swift`.

- [ ] **Step 1:** Failing tests: connect with a locked fake sends `FE 06` without a call to `beginUnlock`; declined → `.cached`, no second `FE 06`; quit during the flow sends `FE 08`; status read failure sends no `FE 06`.
- [ ] **Step 2:** In `LiveKeys`, when `enterIfUnlocked` reads locked, call the existing flow start (shared with `beginUnlock`) and return true; add `recoverIfUnlocked()` with the old behaviour and call it from `LiveCoordinator.recover`.
- [ ] **Step 3:** In `LiveCoordinator.connected` switch on `EntryResult`: `.live` → `mayBeUnlocked = true`; `.unlocking` → `mode = .unlocking` (`lockIfOwed` already locks for it); `.cached` → nothing. Test: connect → declined leaves `lockPending == false` (Unlock… enabled).
- [ ] **Step 4:** Remove `cancelUnlock` from `KeyboardSession`, `SessionEvent`, `SessionCore`, `LiveCoordinator`; update the affected existing tests (`lockedAtConnectOwesNoLock`, cancel tests at the session level). Keep `LiveKeys.cancelUnlock` (internal).
- [ ] **Step 5:** `swift test`; commit "Start the unlock flow on connect".

---

## Task 2: Hint in the ghost — implements 2

**Covers:** 2.1, 2.2
**Difficulty:** Normal
**Blocked by:** none

Files: create `Sources/CornixGhost/UnlockHintView.swift`; modify `GhostView.swift`, `HUDView.swift`, `AppDelegate.swift`, `OverlayController.swift`; delete `Sources/CornixGhost/UnlockPromptController.swift`; tests `UnlockPromptTests.swift`.

- [ ] **Step 1:** Keep `UnlockPrompt.text` tests; adjust `UnlockPromptState` doc comment (no panel).
- [ ] **Step 2:** `UnlockHintView` shows `UnlockPrompt.text(...)` and `Keep holding… n` (compact style, rounded bold white like `LayerBadge`).
- [ ] **Step 3:** In `GhostView` the centre-gap badge, the HUD pill text and the placeholder badge render `UnlockHintView` while `state.isUnlocking`, else the layer name; pass the state from `AppDelegate` via `OverlayController`.
- [ ] **Step 4:** Delete `UnlockPromptController.swift` and its wiring in `AppDelegate.startLiveUI`.
- [ ] **Step 5:** `swift build` (zero warnings); commit "Show the unlock hint in the ghost".

---

## Task 3: Docs and verification — implements 3

**Covers:** 3.1
**Difficulty:** Easy
**Blocked by:** Task 1, Task 2

Files: modify `docs/design.md` (lifecycle diagram line and "Unlock…" bullets that still say opt-in), `README.md` (already drafted; adjust to the shipped wording).

- [ ] **Step 1:** Fix the remaining opt-in wording in `docs/design.md`.
- [ ] **Step 2:** `swift build` and `swift test`; check idle footprint note unchanged (no timer added). Commit.

---

## Scenario → test

- Locked at connect → `LiveKeysTests.lockedAtConnectStartsUnlock` / `KeyboardSessionTests.lockedConnectStartsUnlockWithoutUserAction`
- Already unlocked at connect → existing `unlockedAtConnectGoesLive`
- Status read fails → `LiveKeysTests.statusFailureSendsNoUnlockStart`
- Declined is not retried → `LiveKeysTests.declinedAutoFlowNotRetried`
- Paused keyboard → existing Entropy/manual pause tests extended to assert no `FE 06` and no device open
- Suspended at connect → `LiveCoordinatorTests.suspendedConnectDoesNotAutoUnlock`
- Declined keeps Unlock… available → `LiveCoordinatorTests.declinedAutoFlowKeepsUnlockAvailable`
- Pause during the automatic flow → `KeyboardSessionTests.entropyDuringAutoUnlockSendsLock`
- Quit during the automatic flow → `LiveCoordinatorTests.quitDuringAutoUnlockSendsLock`
- Unlock succeeds → `LiveKeysTests.autoUnlockSucceedsThenPolls`
- Countdown bounces → existing `LiveKeysTests` bounce test
- Unlock unavailable → existing `beginUnlockIgnoredWhenNotConnected` / `...WhenPaused` plus `unlockIgnoredWhileUnlocking`
- Legends / Missing legend → `UnlockPromptTests` (text)
- No separate window → no `UnlockPromptController` type remains (build check) and `UnlockPromptTests.stateFollowsTheFlow`
- Hint ends with the flow → `UnlockPromptTests.stateFollowsTheFlow`
- Cancel → `LiveKeysTests.stopDuringFlowSendsNoLockForTheFlow` (existing cancel tests re-pointed at stop/unplug)

## Addendum: no lock on quit (after the first real-keyboard run)

Spec/design/proposal/brainstorm updated; code: `LiveCoordinator.lockNow` → `quitNow` (stops without `FE 08`, except mid-countdown), `KeyboardSession.stopAndLock` → `stopForQuit`.

- Quit while live / after silent live entry / while suspended → `KeyboardSessionTests.stopForQuitWhileLiveLeavesKeyboardUnlocked`, `stopForQuitWhileSuspendedLeavesKeyboardUnlocked`, `LiveCoordinatorTests.silentLiveEntrySetsMayBeUnlockedAndQuitKeepsItUnlocked`
- Quit during the unlock countdown → `KeyboardSessionTests.stopForQuitWhileUnlockingEndsTheCountdown`, `LiveCoordinatorTests.quitDuringAutoUnlockSendsLock`
- Quit after a failed poll / pause still locks → `KeyboardSessionTests.failedPollWithStatusStillFailingKeepsLockPendingForYield`
- Bounded quit → `KeyboardSessionTests.quitIsBoundedWhilePollHangs`, `quitWhileEntryStatusPendingSendsNoLock`
- Next launch goes live → `KeyboardSessionTests.unlockedAtConnectGoesLive` plus the real-keyboard run

## Addendum 2: Lock Keyboard on Quit option (after PR #20 was opened)

New contracts (internal): `Settings.lockKeyboardOnQuit: Bool` (key `lockKeyboardOnQuit`, default false); `KeyboardMenu.Action.toggleLockOnQuit`; `KeyboardMenu.Input.lockKeyboardOnQuit`; `KeyboardSession.stopForQuit(timeout:lockKeyboard:)` (default false); `SessionCore.quitNow(lockKeyboard:)`; `LiveCoordinator.quitNow(lockKeyboard:)`.

- Quit while live (off) → `stopForQuitWhileLiveLeavesKeyboardUnlocked`; (on) → `stopForQuitWithLockOptionWhileLiveLocks`
- Quit while suspended (on) → `stopForQuitWithLockOptionWhileSuspendedLocks`
- Lock on quit in cached mode → `stopForQuitWithLockOptionInCachedModeSendsNothing`
- Quit after a failed poll (on) → `stopForQuitWithLockOptionAfterFailedPollLocks`; coordinator → `LiveCoordinatorTests.quitWithLockOptionLocksAfterSilentLiveEntry`
- Lock on quit toggle → `SettingsTests.lockKeyboardOnQuitDefaultsToFalseAndPersists`, `LiveMenuTests.keyboardItemsAreExactlyTheAllowedOnes`
