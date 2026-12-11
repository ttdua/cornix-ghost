## MODIFIED Requirements

### Requirement: Opt-in live mode
On connect the session MUST read the unlock status (`FE 05`): unlocked → live silently; locked → the session SHALL start the unlock flow itself (`FE 06`) without any user action; a status read failure → cached mode with no prompt, window or alert. The automatic start happens once per connection, only for a connected keyboard that is not paused and while polling is not suspended (ghost hidden, Mac asleep or screen locked); otherwise the mode stays cached and **Unlock…** remains available. A declined or failed flow MUST end in cached mode without an alert and MUST NOT be retried automatically; the user retries with **Unlock…**.

#### Scenario: Locked at connect
- **WHEN** a keyboard that reports locked connects
- **THEN** `FE 06` is sent without user action and the mode is unlocking

#### Scenario: Already unlocked at connect
- **WHEN** a keyboard that reports unlocked connects
- **THEN** polling starts without any prompt

#### Scenario: Status read fails
- **WHEN** the unlock status request times out at connect
- **THEN** the mode is cached, no `FE 06` is sent and no error is shown

#### Scenario: Declined is not retried
- **WHEN** the automatic flow ends declined
- **THEN** the mode is cached and no second `FE 06` is sent

#### Scenario: Paused keyboard
- **WHEN** Entropy or the manual pause applies
- **THEN** no device is opened and no unlock starts

#### Scenario: Suspended at connect
- **WHEN** a locked keyboard connects while the ghost is hidden, the Mac is asleep or the screen is locked
- **THEN** no `FE 06` is sent and Unlock… stays available

#### Scenario: Declined keeps Unlock… available
- **WHEN** the automatic flow ends declined
- **THEN** the menu offers "Live keys: off — Unlock…" enabled

#### Scenario: Pause during the automatic flow
- **WHEN** Entropy launches while the automatic flow runs
- **THEN** `FE 08` is sent before the device closes

#### Scenario: Quit during the automatic flow
- **WHEN** the app quits while the automatic flow runs
- **THEN** `FE 08` is sent (see "Lock on exit and yield")

### Requirement: Unlock flow
**Unlock…** SHALL start unlock only while a keyboard is connected, locked and not paused: read `FE 05`, send `FE 06`, then poll `FE 07` back-to-back, publishing the unlock keys and the remaining counter. The automatic start on connect runs the same flow. The flow MUST accept a counter that rises again (BLE bounce) without failing. It ends with live when the keyboard reports unlocked, or back in cached mode when the keyboard stops being in progress while locked or a request fails. There is no user cancel and no Cancel button; the flow stops only when the session stops it. Unplug and device switch stop it without `FE 08`; a pause (Entropy or manual) or quit during the flow sends `FE 08` before the device closes, as for live mode.

#### Scenario: Unlock succeeds
- **WHEN** the flow runs and the fake keyboard reports unlocked after some polls
- **THEN** the hint disappears and key polling starts

#### Scenario: Countdown bounces
- **WHEN** the remaining counter goes 2, 1, 2
- **THEN** the flow continues and the hint shows each value

#### Scenario: Cancel
- **WHEN** the keyboard is unplugged or the device is switched while the flow is still polling
- **THEN** unlock polling stops, the hint disappears, the mode is cached and no `FE 08` is sent for the flow

#### Scenario: Unlock unavailable
- **WHEN** Unlock… is chosen with no keyboard, while paused, while unlocking or while already live
- **THEN** nothing is sent

### Requirement: Unlock prompt
While the unlock flow runs the ghost SHALL show "Hold " followed by the legends of the unlock keys from cached layer 0 joined with " + ", and the countdown, in place of the layer name: in the centre gap between the halves, in the HUD pill in HUD mode, and in the placeholder badge when no layout is cached. A key whose legend is empty MUST be shown as "row,col". No separate window, panel or button SHALL appear, and the hint MUST NOT run a timer or animation of its own. While editing the position, the edit hints win over the unlock hint. When the flow ends the layer name returns.

#### Scenario: Legends
- **WHEN** the unlock keys are (1,1) and (1,2) and layer 0 holds A and S there
- **THEN** the centre gap reads "Hold A + S"

#### Scenario: Missing legend
- **WHEN** an unlock key has no legend on layer 0
- **THEN** the hint shows its "row,col" text instead

#### Scenario: No separate window
- **WHEN** the unlock flow runs
- **THEN** no panel or window other than the ghost is shown

#### Scenario: Hint ends with the flow
- **WHEN** the flow ends in live or cached mode
- **THEN** the hint is replaced by the layer name

### Requirement: Lock on exit and yield
The session SHALL send `FE 08` just before the device is closed for a pause (Entropy or manual), after any poll in flight has finished and before the yield hook, while the keyboard is live or may be unlocked. When the app quits it MUST leave a keyboard that is live or already unlocked unlocked, so the next launch goes live without a hold, and MUST NOT send `FE 08`; the one exception is a quit while the unlock countdown still runs, which ends the countdown with `FE 08`. "Live" here includes the states where polling is suspended (hidden, asleep, screen locked). It MUST NOT send `FE 08` on sleep, screen lock, hiding the ghost, unplug or a device switch, nor when the keyboard is known to be locked (cached mode).

#### Scenario: Quit while live
- **WHEN** the app quits while live
- **THEN** no `FE 08` is sent and the keyboard stays unlocked

#### Scenario: Entropy launches while live
- **WHEN** Entropy launches while live
- **THEN** polling stops, `FE 08` is sent, then the hook runs, then the device closes

#### Scenario: Sleep does not lock
- **WHEN** the Mac sleeps while live
- **THEN** no `FE 08` is sent

#### Scenario: Quit after silent live entry
- **WHEN** the keyboard was already unlocked at connect and the app quits
- **THEN** no `FE 08` is sent

#### Scenario: Quit while suspended
- **WHEN** the app quits while live but polling is suspended
- **THEN** no `FE 08` is sent

#### Scenario: Quit during the unlock countdown
- **WHEN** the app quits while the unlock flow still counts down
- **THEN** `FE 08` is sent so no half-finished unlock stays pending

#### Scenario: Next launch goes live
- **WHEN** the app is launched again while the keyboard is still unlocked
- **THEN** it goes live without a prompt and without any key hold

#### Scenario: Device switch while live
- **WHEN** the session switches to another device while live
- **THEN** polling stops and no `FE 08` is sent

#### Scenario: Cached mode quit
- **WHEN** the app quits in cached mode
- **THEN** no `FE 08` is sent

### Requirement: Lock robustness
The session MUST keep the lock pending after a failed poll or status read until a status says locked or a lock succeeds, so a later pause still sends `FE 08`; quitting does not clear it and does not send it. A failed lock MUST be logged and MUST NOT stop the yield hook or the close. Quitting MUST NOT block the main thread for more than about 300 ms, and the quit path MUST NOT deliver updates to the main thread.

#### Scenario: Quit after a failed poll
- **WHEN** a poll timed out, the status cannot be read and the app quits
- **THEN** no `FE 08` is sent, and a later pause for Entropy would still send it

#### Scenario: Lock failure does not block the yield
- **WHEN** `FE 08` fails while yielding to Entropy
- **THEN** the hook still runs and the device is closed

#### Scenario: Bounded quit
- **WHEN** a poll hangs and the app quits
- **THEN** the app finishes quitting within about 300 ms of blocking
