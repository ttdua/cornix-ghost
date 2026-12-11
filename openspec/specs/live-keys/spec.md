# live-keys Specification

## Purpose

Opt-in live mode: after the user chooses Unlock… and holds the unlock keys (or when the keyboard is already unlocked at connect), held keys light up on the ghost over USB and Bluetooth. Covers the unlock flow and prompt, key polling with diffs, highlight and reset, locking the keyboard on quit and before yielding to Entropy, pausing polling while hidden, asleep or screen-locked, and the menu item and hotkey. The app never starts an unlock by itself.

## Requirements

### Requirement: Opt-in live mode
Live mode SHALL start only when the keyboard is already unlocked at connect or the user chooses **Unlock…**. On connect the session MUST read the unlock status (`FE 05`): unlocked → live silently; locked, or any failure → cached mode with no prompt, window or alert. The session MUST NOT start unlock (`FE 06`) on its own.

#### Scenario: Locked at connect
- **WHEN** a keyboard that reports locked connects
- **THEN** the mode is cached, no `FE 06` is sent and no prompt is shown

#### Scenario: Already unlocked at connect
- **WHEN** a keyboard that reports unlocked connects
- **THEN** polling starts without any prompt

#### Scenario: Status read fails
- **WHEN** the unlock status request times out at connect
- **THEN** the mode is cached and no error is shown

### Requirement: Unlock status and poll parsing
`VialProtocol` SHALL parse the `FE 05` reply into unlocked, in-progress and the list of unlock key positions (row, col byte pairs from byte 2); a pair whose row or column byte is `0xFF` MUST be skipped. It SHALL parse the `FE 07` reply into unlocked, in-progress and remaining counter. The unlocked and in-progress flags are true only when their byte equals 1. A reply shorter than the fields it needs MUST fail with an error.

#### Scenario: Unlock keys with empty slots
- **WHEN** an `FE 05` reply is `00 00 01 01 01 02` followed by `FF` bytes
- **THEN** the parsed unlock keys are (1,1) and (1,2) and the state is locked, not in progress

#### Scenario: Poll while unlocking
- **WHEN** an `FE 07` reply is `00 01 06`
- **THEN** the parsed state is locked, in progress, remaining 6

#### Scenario: Short reply
- **WHEN** an `FE 05` reply has fewer than 2 bytes
- **THEN** parsing throws

### Requirement: Matrix bitmap decode
`VialProtocol` SHALL decode the `02 03` reply into the set of pressed (row, col) positions: after two header bytes, each row takes `(cols + 7) / 8` bytes, the byte for columns 0–7 being last in the row and bit `col % 8` marking the column. A reply too short for `rows × bytes per row` MUST fail with an error.

#### Scenario: Cornix matrix
- **WHEN** an 8×7 reply is `02 03 00 06` followed by zeros
- **THEN** the pressed set is (1,1) and (1,2)

#### Scenario: All zeros
- **WHEN** the reply body is all zeros
- **THEN** the pressed set is empty

#### Scenario: Truncated reply
- **WHEN** the reply holds fewer bytes than the matrix needs
- **THEN** decoding throws

### Requirement: Unlock flow
**Unlock…** SHALL start unlock only while a keyboard is connected, locked and not paused: read `FE 05`, send `FE 06`, then poll `FE 07` back-to-back, publishing the unlock keys and the remaining counter. The flow MUST accept a counter that rises again (BLE bounce) without failing. It ends with live when the keyboard reports unlocked, back in cached mode when the keyboard stops being in progress while locked, or when the user cancels; cancel MUST NOT send `FE 08`.

#### Scenario: Unlock succeeds
- **WHEN** Unlock… is chosen and the fake keyboard reports unlocked after some polls
- **THEN** the prompt closes and key polling starts

#### Scenario: Countdown bounces
- **WHEN** the remaining counter goes 2, 1, 2
- **THEN** the flow continues and the prompt shows each value

#### Scenario: Cancel
- **WHEN** the user cancels during unlock, while the flow is still polling
- **THEN** unlock polling stops, the prompt closes, the mode is cached and no `FE 08` is sent

#### Scenario: Unlock unavailable
- **WHEN** Unlock… is chosen with no keyboard, while paused, or while already live
- **THEN** nothing is sent

### Requirement: Unlock prompt
The unlock prompt SHALL show "Hold " followed by the legends of the unlock keys from cached layer 0 joined with " + ", the countdown and a Cancel button. A key whose legend is empty MUST be shown as "row,col". The prompt MUST NOT run a timer or animation of its own.

#### Scenario: Legends
- **WHEN** the unlock keys are (1,1) and (1,2) and layer 0 holds A and S there
- **THEN** the prompt reads "Hold A + S"

#### Scenario: Missing legend
- **WHEN** an unlock key has no legend on layer 0
- **THEN** the prompt shows its "row,col" text instead

### Requirement: Key polling and diffs
While live and not suspended, a loop off the main thread SHALL request `02 03` with one request in flight. On USB consecutive requests start at least 1/60 s apart; on Bluetooth the next request starts when the reply arrives. The loop MUST publish only the pressed positions that changed; a poll with the same set publishes nothing. Because a locked keyboard reports an all-zero matrix, the loop MUST also read `FE 05` at a low rate (about once a second) to notice a lock.

#### Scenario: Diff only
- **WHEN** three polls return the same pressed set
- **THEN** one change is published, not three

#### Scenario: USB cap
- **WHEN** the fake USB device answers instantly
- **THEN** no more than 60 requests start per second

#### Scenario: Lock noticed while idle
- **WHEN** no key is pressed and the fake keyboard becomes locked
- **THEN** a status read within about two seconds returns the session to cached mode

#### Scenario: Bluetooth pacing
- **WHEN** the fake Bluetooth device answers after 30 ms
- **THEN** each request starts right after the previous reply

### Requirement: Failure and reset handling
A timeout or error on a poll ends live and clears all highlights, and the session MUST then read the unlock status again (retrying a few times) and keep treating the keyboard as possibly unlocked until a status says locked or a lock succeeds; an unplug and re-attach re-checks the status on connect. A failure to read the unlock keys, start unlock or poll it ends the flow in cached mode with no alert. While unlocking, Unlock… MUST do nothing.

#### Scenario: Poll timeout
- **WHEN** a matrix poll times out while live
- **THEN** the mode becomes cached and no highlight stays lit

#### Scenario: Poll timeout leaves lock pending
- **WHEN** a matrix poll times out and the keyboard stays unlocked
- **THEN** the session returns to live after the status read, or, if it cannot read the status, still sends `FE 08` on quit

#### Scenario: Unlock start fails
- **WHEN** `FE 06` fails
- **THEN** the flow ends in cached mode, the prompt closes and no alert is shown

#### Scenario: Second Unlock while unlocking
- **WHEN** Unlock… is chosen while the flow runs
- **THEN** no second `FE 06` is sent

### Requirement: Highlight reset
All highlights MUST be cleared whenever live stops (lock, pause, yield, unplug, device switch, suspension), the layer tracker MUST be reset to base at the same time, and the diff baseline MUST be empty when polling resumes.

#### Scenario: Highlights cleared on pause
- **WHEN** a key is held and the session is paused
- **THEN** that key is no longer highlighted

#### Scenario: Resume baseline
- **WHEN** polling resumes after suspension
- **THEN** keys still held are published as pressed

#### Scenario: Tracker reset on pause
- **WHEN** layer 1 is tracked and the session is paused
- **THEN** layer 0 is shown and the tracker is at base

### Requirement: Held-key highlight
A key whose matrix position is pressed SHALL be drawn highlighted. A press or release MUST notify only the observer of that key's position (other positions receive no change) and the highlight MUST NOT start an animation. Keys with no matrix position in the layout (e.g. unmapped) are ignored.

#### Scenario: One key redraws
- **WHEN** one key is pressed while others are idle
- **THEN** only that position's press state changes and the other positions' observers receive no change

#### Scenario: Release
- **WHEN** the key is released
- **THEN** its highlight is removed

### Requirement: Return to cached mode
When the keyboard stops being unlocked while live (status says locked), the session SHALL return to cached mode silently: polling stops, held-key highlights clear, the menu offers Unlock… again, and no prompt or alert appears.

#### Scenario: Keyboard locks itself
- **WHEN** a periodic status read reports locked while live
- **THEN** the mode becomes cached, highlights clear and nothing is shown

### Requirement: Lock on exit and yield
The session SHALL send `FE 08` when the app quits and just before the device is closed for a pause (Entropy or manual), after any poll in flight has finished and before the yield hook. "Live" here includes the states where polling is suspended (hidden, asleep, screen locked). It MUST NOT send `FE 08` on sleep, screen lock, hiding the ghost, unplug or a device switch, nor when the keyboard is known to be locked (cached mode).

#### Scenario: Quit while live
- **WHEN** the app quits while live
- **THEN** `FE 08` is sent before the process exits

#### Scenario: Entropy launches while live
- **WHEN** Entropy launches while live
- **THEN** polling stops, `FE 08` is sent, then the hook runs, then the device closes

#### Scenario: Sleep does not lock
- **WHEN** the Mac sleeps while live
- **THEN** no `FE 08` is sent

#### Scenario: Quit after silent live entry
- **WHEN** the keyboard was already unlocked at connect and the app quits
- **THEN** `FE 08` is sent

#### Scenario: Quit while suspended
- **WHEN** the app quits while live but polling is suspended
- **THEN** `FE 08` is sent

#### Scenario: Device switch while live
- **WHEN** the session switches to another device while live
- **THEN** polling stops and no `FE 08` is sent

#### Scenario: Cached mode quit
- **WHEN** the app quits in cached mode
- **THEN** no `FE 08` is sent

### Requirement: Lock robustness
The session MUST keep the lock pending after a failed poll or status read until a status says locked or a lock succeeds. A failed lock MUST be logged and MUST NOT stop the yield hook or the close. Quitting MUST NOT block the main thread for more than about 300 ms, and the lock path MUST NOT deliver updates to the main thread before `FE 08` is sent.

#### Scenario: Quit after a failed poll
- **WHEN** a poll timed out, the status cannot be read and the app quits
- **THEN** `FE 08` is still sent

#### Scenario: Lock failure does not block the yield
- **WHEN** `FE 08` fails while yielding to Entropy
- **THEN** the hook still runs and the device is closed

#### Scenario: Bounded quit
- **WHEN** the keyboard does not answer `FE 08` on quit
- **THEN** the app finishes quitting within about 300 ms of blocking

### Requirement: Polling suspension
Polling SHALL stop while the ghost is hidden (Show Ghost off, or hidden by Hide When Unplugged), the Mac sleeps or the screen is locked, using notifications and no timer. When the last reason clears, the session MUST read `FE 05` and resume polling without user action if the keyboard is still unlocked, or return to cached mode silently if not.

#### Scenario: Hidden
- **WHEN** the ghost is hidden while live
- **THEN** no request is sent until it is shown again

#### Scenario: Wake still unlocked
- **WHEN** the Mac wakes and the status reads unlocked
- **THEN** polling resumes and no unlock is requested

#### Scenario: Wake locked
- **WHEN** the Mac wakes and the status reads locked
- **THEN** the mode is cached and no prompt appears

### Requirement: Live menu item and hotkey
The menu SHALL show "Live keys: off — Unlock…" (enabled) while connected, locked and not paused, "Live keys: on" (disabled) while live, and a disabled "Live keys: off" otherwise. A hotkey action **Unlock…** SHALL exist, appear in the Shortcuts window with no default shortcut, and act like the menu item.

#### Scenario: Locked menu
- **WHEN** the menu opens in cached mode with a keyboard connected
- **THEN** the item reads "Live keys: off — Unlock…" and is enabled

#### Scenario: Live menu
- **WHEN** the menu opens while live
- **THEN** the item reads "Live keys: on"

#### Scenario: Unlock hotkey
- **WHEN** the Unlock… shortcut fires while connected and locked
- **THEN** the unlock flow starts as from the menu

#### Scenario: Unlock hotkey default
- **WHEN** the Shortcuts window is opened on fresh settings
- **THEN** it lists Unlock… with no shortcut assigned

#### Scenario: Paused menu
- **WHEN** the menu opens while paused
- **THEN** the item is disabled
