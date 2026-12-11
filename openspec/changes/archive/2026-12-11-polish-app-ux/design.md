## Context

`AppDelegate.menuNeedsUpdate` builds the whole menu flat from `KeyboardMenu`, `DisplayMenu` and inline code. `SMAppService` login item, the debug-only `FixtureImport` and the placeholder text already exist. `LayerNamesWindow` and `ShortcutsWindow` are titled `NSWindow`s. The overlay is a borderless transparent `NSPanel`.

## Goals / Non-Goals

**Goals:**
- A grouped menu whose structure is pure data, so it is unit-tested like `DisplayMenu` and `KeyboardMenu`.
- A borderless, transparent welcome and About card sharing one SwiftUI card style.
- One-time welcome via a stored flag.

**Non-Goals:**
- Display modes, key visuals, legends, unlock logic, CI.
- An automatic update check or any network code.
- Changing hotkeys, settings keys or item titles.

## Decisions

- **Menu structure as data.** A new `MenuLayout` (pure, no AppKit) lists the top-level entries and the submenu each item belongs to; `AppDelegate` renders it. Why: the issue demands a checklist of items and purposes, and a testable structure keeps that checklist honest. Alternative: keep inline `addItem` calls; rejected because the grouping could not be tested.
- **Borderless cards.** A `CardWindow` helper creates a borderless, non-opaque, clear-background `NSPanel` hosting a SwiftUI view on a `NSVisualEffectView` material with rounded corners, closable by button and Esc, not click-through. Why: the user wants a look consistent with the overlay and not a dialog. A borderless panel cannot become key by default, so the subclass overrides `canBecomeKey` for Esc and the button.
- **Welcome flag.** `Settings.hasSeenWelcome` (default false) is set when the card is closed. The card opens from `applicationDidFinishLaunching` only while the flag is false, after the status item exists. Reopen from About does not touch the flag.
- **Update link.** `NSWorkspace.shared.open(AppInfo.releasesURL)`; no `URLSession`.
- **Licences.** Text in the About view from constants in `AppInfo`; the same two copyright lines as `LICENSE`.
- **Accessibility.** Status item button gets an accessibility label and help; card buttons and images are labelled; menu titles stay plain text so VoiceOver reads them.
- **Empty state.** While no layout is cached the status area adds a disabled line "Connect the keyboard once to load its layout"; the overlay placeholder is unchanged.
- **Launch at Login.** Existing `SMAppService` code stays; shown only when running from a `.app`.

## Risks / Trade-offs

- [Borderless panel never gets key focus] → override `canBecomeKey`; verify Esc and button by hand.
- [Menu grouping adds one click] → Show Ghost and Reset Layer stay at top level.
- [Welcome shown over the overlay on first run] → card level above the overlay, dismissed once.
- [Transparent card unreadable on busy backgrounds] → use a blur material, not plain clear.
