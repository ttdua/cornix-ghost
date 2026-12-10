# keyboard-session Specification

## Purpose

The connection lifecycle of the ghost: device choice, refresh of the cached layout on every connect, Reload Layout, connection status, the Entropy gate and Hide When Unplugged.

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
The menu SHALL have **Reload Layout**, which forces a read even if connected and unchanged. It SHALL be disabled when not connected or paused.

#### Scenario: Reload shows an edit
- **WHEN** the keyboard's keymap changed and Reload Layout runs
- **THEN** the changed layout is shown and cached

#### Scenario: Disabled when not connected
- **WHEN** no keyboard is connected
- **THEN** Reload Layout is disabled

#### Scenario: Disabled when paused
- **WHEN** the state is paused for Entropy
- **THEN** Reload Layout is disabled

### Requirement: Connection status
The menu SHALL show the connection state as a status line "Keyboard: USB", "Keyboard: Bluetooth", "Keyboard: Not connected" or "Paused — Entropy is open", and "Layout from <date>" (the cache file's date) when a layout is cached. Unplug and replug MUST update the status.

#### Scenario: Status follows plug events
- **WHEN** the keyboard is unplugged and plugged back
- **THEN** the status goes to "Keyboard: Not connected" and back to "Keyboard: USB"

#### Scenario: Layout date
- **WHEN** a layout is cached
- **THEN** the menu shows "Layout from" followed by the date

### Requirement: Entropy gate
While a process with bundle ID `com.ergohaven.entropy` runs, the session MUST NOT open the keyboard and MUST close an open one; the cached layout stays shown. When Entropy quits the session SHALL identify and refresh again.

#### Scenario: Entropy running at launch
- **WHEN** the app starts while Entropy runs
- **THEN** no device is opened and the status is "Paused — Entropy is open"

#### Scenario: Entropy launches while connected
- **WHEN** Entropy starts while connected
- **THEN** the device is closed and the status becomes paused

#### Scenario: Entropy quits
- **WHEN** Entropy quits
- **THEN** the session reconnects and refreshes the layout

### Requirement: Hide When Unplugged
The menu SHALL have a **Hide When Unplugged** toggle, stored in settings, default off. When on, the ghost MUST be hidden while the state is "Not connected". On connect it SHALL be shown again only if Show Ghost is on; effective visibility is `Show Ghost && !(toggle && Not connected)`. The paused state MUST NOT count as unplugged, and the Show Ghost setting MUST NOT be overwritten.

#### Scenario: Hidden when unplugged
- **WHEN** the toggle is on and the keyboard is unplugged
- **THEN** the ghost is hidden, and visible again after replug

#### Scenario: Paused stays visible
- **WHEN** the toggle is on and the state is paused for Entropy
- **THEN** the ghost stays visible

#### Scenario: Manually hidden stays hidden
- **WHEN** the toggle is on, Show Ghost is off, and the keyboard is plugged in
- **THEN** the ghost stays hidden

#### Scenario: Toggle off
- **WHEN** the toggle is off and the keyboard is unplugged
- **THEN** the ghost visibility follows only Show Ghost

### Requirement: No main-thread HID
All HID I/O and layout decoding SHALL run off the main thread; the main thread receives only connection-state changes and replaced layouts, and no timer or polling runs while nothing changes.

#### Scenario: Responsive during refresh
- **WHEN** a Bluetooth refresh takes about 2 s
- **THEN** the overlay and menu stay responsive

#### Scenario: Idle
- **WHEN** the session is connected and nothing changes
- **THEN** no timer fires and no HID traffic occurs
