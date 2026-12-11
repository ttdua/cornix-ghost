## MODIFIED Requirements

### Requirement: Keyboard-dependent features deferred
Idle dimming (it needs key activity), hold-action and LED-color toggles SHALL NOT be present. Only the connection status, layout date, Reload Layout, Pause / Resume, Hide When Unplugged and Live keys items of the `keyboard-session` and `live-keys` capabilities are allowed in the menu.

#### Scenario: No device UI
- **WHEN** the menu is opened
- **THEN** it has no idle-dimming, hold-action or LED-color items, and its keyboard items are exactly status, layout date, Reload Layout, Pause / Resume, Hide When Unplugged and Live keys

### Requirement: Idle performance budget
With the ghost idle, with or without a cached layout shown, the app SHALL use under 30 MiB physical footprint and about 0 % CPU, and MUST run no timer, polling or animation while nothing changes. Live mode with no key moving counts as idle for the main thread: it MUST stay at about 0 % CPU and publish nothing; the cost of the off-main polling thread is measured and reported, not budgeted to zero.

#### Scenario: No timers or animation when idle
- **WHEN** the ghost is idle and nothing changes
- **THEN** no `Timer`, `TimelineView` or running animation exists in the app (key-press effects and trackball code are removed)

#### Scenario: Idle footprint
- **WHEN** the built app idles for a minute with the ghost visible
- **THEN** `footprint <pid>` reports under 30 MiB and CPU is about 0 %

#### Scenario: Live idle footprint
- **WHEN** the app is live with no key moving for a minute
- **THEN** `footprint <pid>` reports under 30 MiB and the main thread is about 0 % CPU

### Requirement: No ZSA-specific code
`Sources/` SHALL contain no Oryx, Keymapp, Voyager, ZSA, Navigator or trackball code or text, except one comment crediting Voyager Ghost. The app MUST NOT link sqlite or check for updates, and MUST NOT communicate with a keyboard other than the Vial raw HID exchange of the `vial-protocol` capability (reads, unlock, lock and matrix state; never keymap writes).

#### Scenario: Source grep
- **WHEN** `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` is run
- **THEN** it matches only the single credit comment

#### Scenario: No network or HID
- **WHEN** the app runs idle with no keyboard attached
- **THEN** it opens no HID device and makes no network request (the scenario is intentionally narrowed to "no keyboard attached")
