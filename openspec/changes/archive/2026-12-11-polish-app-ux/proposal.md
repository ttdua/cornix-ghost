## Why

The menu is a flat list of about 25 items, and a first launch shows an overlay with no explanation of what the app does or why the keyboard must be connected once. Cornix Ghost should feel like a finished app: a short, grouped menu where every item has a purpose, a first-run welcome, an About window with licences, a way to find updates and a launch-at-login option.

## What Changes

**Menu**
- From: one flat menu of overlay, layer, appearance and keyboard items.
- To: status lines, Show Ghost and Reset Layer on top, then grouped submenus Display, Layers, Position, Appearance and Keyboard, then Shortcuts…, Launch at Login, Check for Updates…, About and Quit. Every existing item stays reachable under the same title.
- Impact: non-breaking; no setting or hotkey changes.

**First run**
- A borderless, transparent welcome card appears once on a fresh profile, explains the app and the one-time unlock hold, and can be reopened from About.

**About**
- A borderless card with icon, version, project link and the licences (Voyager Ghost MIT, Cornix Ghost MIT).

**Updates**
- Check for Updates… opens the GitHub Releases page in the browser. The app makes no network request itself.

**Spec wording**
- From: the app MUST NOT check for updates; the menu keyboard items are exactly six.
- To: the app makes no network request and only opens the Releases URL on request; the keyboard items live in the Keyboard submenu.

**Accessibility and wording**: consistent titles, accessibility labels on the status item and the new windows.

## Capabilities

### New Capabilities
- `app-menu-onboarding`: the grouped menu and the purpose of each item, the first-run welcome, the About window, Launch at Login and the update link.

### Modified Capabilities
- `overlay-app-shell`: "No ZSA-specific code" (update link allowed) and "Keyboard-dependent features deferred" (items are listed by their submenu).

## Impact

- Code: `AppDelegate.swift` (menu build), `KeyboardMenu.swift`, `MenuTitles.swift`, `Settings.swift` (`hasSeenWelcome`), new welcome and About windows, `ShortcutsWindow.swift` and `LayerNamesWindow.swift` wording, README.
- No new dependency, no HID change, no change to display modes, key visuals, legends, unlock logic or CI.
- Idle budget unchanged: the windows draw only while open.
