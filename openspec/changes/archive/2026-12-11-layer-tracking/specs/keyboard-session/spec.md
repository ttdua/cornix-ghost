## MODIFIED Requirements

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
