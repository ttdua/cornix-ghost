## 1. Menu structure as data

Blocked by: none

- [x] 1.1 Add `MenuLayout` (pure values: top-level entries, submenus, item titles, purpose lines) and tests for the order, submenu contents and non-empty purposes
- [x] 1.2 Add the connect-once status line rule and its test
- [x] 1.3 Add `AppInfo.releasesURL` and the licence notice constants

## 2. Render the grouped menu

Blocked by: 1

- [x] 2.1 Render `MenuLayout` in `AppDelegate.menuNeedsUpdate` with the Layers, Position, Appearance and Keyboard submenus and the existing actions
- [x] 2.2 Add Check for Updates… (opens the Releases URL) and About Cornix Ghost; keep Launch at Login `.app`-only with its error alert
- [x] 2.3 Set the status item accessibility label and help

## 3. Borderless cards: welcome and About

Blocked by: 1

- [x] 3.1 Add `Settings.hasSeenWelcome` (default false) with a test
- [x] 3.2 Add the borderless, transparent `CardWindow` helper (blur, Esc, canBecomeKey) and the shared card style
- [x] 3.3 Add the welcome card and show it once at launch; Get Started stores the flag
- [x] 3.4 Add the About card with icon, version, project link, both licence notices and a Welcome button
- [x] 3.5 Add accessibility labels to both cards

## 4. Wording audit and docs

Blocked by: 2, 3

- [x] 4.1 Audit menu, Shortcuts, Layer Names and overlay texts for developer wording, abbreviations and inconsistent titles; fix them
- [x] 4.2 Update the README for the welcome, About, updates link and the grouped menu
- [x] 4.3 Verify app and menu-bar icons at all sizes (`scripts/render-icon.sh`, inspect output)
- [x] 4.4 Run `swift build`, `swift test`, build the app, check idle footprint and CPU, and write the item/purpose checklist for verify
