# keyboard-session Specification

## Purpose

The connection lifecycle of the ghost: device choice, refresh of the cached layout on every connect, Reload Layout, connection status, the Entropy gate, manual Pause / Resume and Hide When Unplugged.

## Requirements

### Requirement: Device choice
`KeyboardSession` SHALL pick among attached Vial devices by this order: (1) the one whose UID is the last-used UID, (2) one whose product contains "Cornix", (3) any other Vial board, shown as connected with its layout not saved as last used, (4) none. A lower choice MUST be used only when no higher one is attached. A Cornix SHALL become last used only when it is the only Cornix attached, already is last used, or none is; otherwise last used MUST NOT change. Closing an uncached board MUST show the last-used layout again.

#### Scenario: Last used wins
- **WHEN** two Vial devices are attached and one has the last-used UID
- **THEN** that one is chosen

#### Scenario: Cornix preferred
- **WHEN** a Cornix and another Vial board are attached and no UID is last used
- **THEN** the Cornix is chosen and the other is ignored

#### Scenario: Other board only
- **WHEN** only a non-Cornix Vial board is attached
- **THEN** it is chosen but not recorded as last used

#### Scenario: Several Cornix keep last used
- **WHEN** two Cornix are attached and a different UID is last used
- **THEN** the first is shown and its layout cached, and the last-used UID does not change

### Requirement: Refresh on connect
On every connect and reconnect the session SHALL identify the keyboard, show the cached layout for its UID at once if one exists, then read the layout in the background and replace and redraw only if it differs from the cache. A failed read MUST leave the shown layout unchanged.

#### Scenario: Cache then refresh
- **WHEN** a keyboard with a cached layout connects and its layout is unchanged
- **THEN** the cached layout shows immediately, no redraw follows and the layout file is not rewritten

#### Scenario: Changed layout
- **WHEN** the keyboard's layout differs from the cache
- **THEN** the model receives the new layout and the cache is saved

#### Scenario: Read fails
- **WHEN** the background read throws
- **THEN** the cached layout stays shown and the session remains connected

#### Scenario: Read fails without cache
- **WHEN** the background read throws and no cache exists
- **THEN** the ghost shows the placeholder badge without the "No layout yet" hint (a keyboard is connected), the status stays "USB" or "Bluetooth", and Reload Layout stays enabled

#### Scenario: Cold start without cache
- **WHEN** a keyboard connects and no cache exists
- **THEN** the layout appears once the read completes and is cached

### Requirement: Reload Layout
The menu SHALL have **Reload Layout**, which forces a read even if connected and unchanged. It SHALL be disabled when not connected or paused (for Entropy or manually).

#### Scenario: Reload shows an edit
- **WHEN** the keyboard's keymap changed and Reload Layout runs
- **THEN** the changed layout is shown and cached

#### Scenario: Disabled when not connected
- **WHEN** no keyboard is connected
- **THEN** Reload Layout is disabled

#### Scenario: Disabled when paused
- **WHEN** the state is paused for Entropy
- **THEN** Reload Layout is disabled

#### Scenario: Disabled when paused manually
- **WHEN** the state is paused manually
- **THEN** Reload Layout is disabled

### Requirement: Connection status
The menu SHALL show the connection state as a status line "Keyboard: USB", "Keyboard: Bluetooth", "Keyboard: Not connected", "Paused — Entropy is open" or "Paused" (manual pause), and "Layout from <date>" (the cache file's date) when a layout is cached. Unplug and replug MUST update the status.

#### Scenario: Status follows plug events
- **WHEN** the keyboard is unplugged and plugged back
- **THEN** the status goes to "Keyboard: Not connected" and back to "Keyboard: USB"

#### Scenario: Layout date
- **WHEN** a layout is cached
- **THEN** the menu shows "Layout from" followed by the date

#### Scenario: Manual pause status
- **WHEN** only the manual pause applies
- **THEN** the status line reads "Paused"

### Requirement: Entropy gate
While a process with bundle ID `com.ergohaven.entropy` runs, the session MUST NOT open the keyboard and MUST close an open one; the cached layout stays shown. When Entropy quits the session SHALL identify and refresh again, unless the manual pause is set, in which case it stays paused until Resume.

#### Scenario: Entropy running at launch
- **WHEN** the app starts while Entropy runs
- **THEN** no device is opened and the status is "Paused — Entropy is open"

#### Scenario: Entropy launches while connected
- **WHEN** Entropy starts while connected
- **THEN** the device is closed and the status becomes paused

#### Scenario: Entropy quits
- **WHEN** Entropy quits and the manual pause is not set
- **THEN** the session reconnects and refreshes the layout

### Requirement: Hide When Unplugged
The menu SHALL have a **Hide When Unplugged** toggle, stored in settings, default off. When on, the ghost MUST be hidden while the state is "Not connected". On connect it SHALL be shown again only if Show Ghost is on; effective visibility is `Show Ghost && !(toggle && Not connected)`. The paused states (Entropy or manual) MUST NOT count as unplugged, and the Show Ghost setting MUST NOT be overwritten.

#### Scenario: Hidden when unplugged
- **WHEN** the toggle is on and the keyboard is unplugged
- **THEN** the ghost is hidden, and visible again after replug

#### Scenario: Paused stays visible
- **WHEN** the toggle is on and the state is paused for Entropy
- **THEN** the ghost stays visible

#### Scenario: Manual pause stays visible
- **WHEN** the toggle is on and the state is paused manually
- **THEN** the ghost stays visible

#### Scenario: Manually hidden stays hidden
- **WHEN** the toggle is on, Show Ghost is off, and the keyboard is plugged in
- **THEN** the ghost stays hidden

#### Scenario: Toggle off
- **WHEN** the toggle is off and the keyboard is unplugged
- **THEN** the ghost visibility follows only Show Ghost

### Requirement: No main-thread HID
All HID I/O and layout decoding SHALL run off the main thread; the main thread receives only connection-state changes, replaced layouts, live-mode changes and held-key diffs, and no timer and no polling run on it, with one exception: while a layer-tap key awaits its hold threshold, one one-shot timer MAY run on the main thread (see `layer-tracking`). While live with no keys moving, the polling loop MAY keep running off the main thread but MUST publish nothing.

#### Scenario: Responsive during refresh
- **WHEN** a Bluetooth refresh takes about 2 s
- **THEN** the overlay and menu stay responsive

#### Scenario: Idle
- **WHEN** the session is connected in cached mode and nothing changes
- **THEN** no timer fires and no HID traffic occurs

#### Scenario: Live with no keys moving
- **WHEN** the session is live and no key changes
- **THEN** no update reaches the main thread

#### Scenario: Layer-tap hold timer
- **WHEN** live and no layer-tap key is held
- **THEN** no timer exists on the main thread

### Requirement: Manual pause
The session SHALL accept a manual pause that has the same effect as the Entropy gate: while it is set the session MUST NOT open the keyboard and MUST close an open one, and the cached layout stays shown. The session SHALL reconnect and refresh the layout only when the last pause reason clears. The manual pause MUST NOT be stored: a new run starts unpaused.

#### Scenario: Pause while connected
- **WHEN** the manual pause is set while connected
- **THEN** the device is closed, no HID traffic follows and the status becomes "Paused"

#### Scenario: Pause before the keyboard is attached
- **WHEN** the manual pause is set and a keyboard is plugged in afterwards
- **THEN** no device is opened and the status stays "Paused"

#### Scenario: Resume reconnects
- **WHEN** the manual pause is cleared and a keyboard is attached and Entropy does not run
- **THEN** the session connects and refreshes the layout

#### Scenario: Entropy wins
- **WHEN** the manual pause is set and Entropy launches
- **THEN** the state is paused for Entropy

#### Scenario: Resume while Entropy runs
- **WHEN** the manual pause is cleared while Entropy runs
- **THEN** the state stays paused for Entropy and no device is opened

#### Scenario: Entropy quits while manually paused
- **WHEN** Entropy quits while the manual pause is set
- **THEN** the state becomes "Paused" and no device is opened

#### Scenario: Not remembered
- **WHEN** the app starts after it was quit while manually paused
- **THEN** the session is not paused

### Requirement: Pause state and menu item
The state SHALL be "paused manually" while only the manual pause applies and "paused for Entropy" whenever Entropy runs. The menu SHALL have an always enabled item titled **Pause** while the manual pause is off and **Resume** while it is on.

#### Scenario: Pause item always enabled
- **WHEN** the menu is opened while no keyboard is connected
- **THEN** the Pause item is enabled

### Requirement: Yield hook
`KeyboardSession` SHALL accept an optional hook that receives the open device, awaited just before the device is closed on entering a pause (manual or Entropy). The default MUST do nothing. The hook MUST NOT be called when no device is open, nor on unplug, a device switch or shutdown. The session MUST send the lock command before calling the hook when it is live; the hook itself is not required to send HID traffic.

#### Scenario: Hook before close
- **WHEN** a pause starts while a device is open
- **THEN** the hook is called once with that device before the device is closed

#### Scenario: No device open
- **WHEN** a pause starts while no device is open
- **THEN** the hook is not called

#### Scenario: Unplug
- **WHEN** the keyboard is unplugged while connected
- **THEN** the hook is not called

#### Scenario: Shutdown
- **WHEN** the session is stopped while a device is open
- **THEN** the hook is not called

#### Scenario: Lock precedes the hook
- **WHEN** a pause starts while live
- **THEN** `FE 08` is sent before the hook is called
