## ADDED Requirements

### Requirement: Paused badge
While the connection state is paused (for Entropy or manually) the overlay SHALL show a small text badge under the layer name, reading "Paused — Entropy is open" or "Paused" to match the state. It MUST NOT be shown in any other state, and drawing it MUST NOT start a timer or animation.

#### Scenario: Badge while paused for Entropy
- **WHEN** the state is paused for Entropy
- **THEN** the overlay shows the text "Paused — Entropy is open"

#### Scenario: Badge while paused manually
- **WHEN** the state is paused manually
- **THEN** the overlay shows the text "Paused"

#### Scenario: No badge otherwise
- **WHEN** the state is USB, Bluetooth or not connected
- **THEN** the overlay shows no paused badge

## MODIFIED Requirements

### Requirement: Keyboard-dependent features deferred
Idle dimming (it needs key activity), hold-action and LED-color toggles, live keys, unlock and polling SHALL NOT be present in this change. Only the connection status, layout date, Reload Layout, Pause / Resume and Hide When Unplugged items of the `keyboard-session` capability are allowed in the menu.

#### Scenario: No device UI
- **WHEN** the menu is opened
- **THEN** it has no unlock, idle-dimming, hold-action or LED-color items, and its keyboard items are exactly status, layout date, Reload Layout, Pause / Resume and Hide When Unplugged
