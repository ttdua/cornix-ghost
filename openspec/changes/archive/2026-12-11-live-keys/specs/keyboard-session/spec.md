## MODIFIED Requirements

### Requirement: No main-thread HID
All HID I/O and layout decoding SHALL run off the main thread; the main thread receives only connection-state changes, replaced layouts, live-mode changes and held-key diffs, and no timer and no polling run on it. While live with no keys moving, the polling loop MAY keep running off the main thread but MUST publish nothing.

#### Scenario: Responsive during refresh
- **WHEN** a Bluetooth refresh takes about 2 s
- **THEN** the overlay and menu stay responsive

#### Scenario: Idle
- **WHEN** the session is connected in cached mode and nothing changes
- **THEN** no timer fires and no HID traffic occurs

#### Scenario: Live with no keys moving
- **WHEN** the session is live and no key changes
- **THEN** no update reaches the main thread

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
