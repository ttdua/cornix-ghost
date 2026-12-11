## MODIFIED Requirements

### Requirement: No ZSA-specific code
`Sources/` SHALL contain no Oryx, Keymapp, Voyager, ZSA, Navigator or trackball code or text, except one comment crediting Voyager Ghost and the Voyager Ghost licence notice shown in About. The app MUST NOT link sqlite, MUST NOT make a network request or check for updates itself (the Check for Updates… item only opens the GitHub Releases page in the browser), and MUST NOT communicate with a keyboard other than the Vial raw HID exchange of the `vial-protocol` capability (reads, unlock, lock and matrix state; never keymap writes).

#### Scenario: Source grep
- **WHEN** `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` is run
- **THEN** it matches only the single credit comment and the Voyager Ghost licence notice of About

#### Scenario: No network or HID
- **WHEN** the app runs idle with no keyboard attached
- **THEN** it opens no HID device and makes no network request (the scenario is intentionally narrowed to "no keyboard attached")

#### Scenario: Update link only opens the browser
- **WHEN** Check for Updates… is chosen
- **THEN** the app only asks the system to open the Releases URL and makes no request itself

### Requirement: Keyboard-dependent features deferred
Idle dimming, hold-action and LED-color toggles SHALL NOT be present. Only the connection status, layout date, Reload Layout, Pause / Resume, Hide When Unplugged, Live keys and Lock Keyboard on Quit items of the `keyboard-session` and `live-keys` capabilities, together with the Display menu's mode list and `Show base layer ghost`, are allowed among the keyboard-dependent menu items; the grouped menu of `app-menu-onboarding` places the last five in the Keyboard submenu.

#### Scenario: No device UI
- **WHEN** the menu is opened
- **THEN** it has no idle-dimming, hold-action or LED-color items, and its keyboard items are exactly the status lines and, in the Keyboard submenu, Reload Layout, Pause / Resume, Hide When Unplugged, Live keys and Lock Keyboard on Quit
