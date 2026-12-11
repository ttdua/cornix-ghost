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
- **THEN** `FE 08` is sent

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
