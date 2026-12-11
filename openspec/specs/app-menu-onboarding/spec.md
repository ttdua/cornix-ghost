# app-menu-onboarding Specification

## Purpose

The grouped status menu of the Cornix Ghost menu-bar app and the purpose of each item, the first-run welcome, the empty state, the About window, the update link, Launch at Login and the accessibility labels that make the app feel finished. The overlay itself is specified by `overlay-app-shell`.

## Requirements

### Requirement: Grouped menu
The status menu SHALL list, in this order: the connection and layout status lines, Show Ghost, Reset Layer, a separator, the submenus Display, Layers, Position, Appearance and Keyboard, a separator, Shortcuts…, Launch at Login, Check for Updates…, About Cornix Ghost and Quit Cornix Ghost. Display SHALL hold the five modes and Show base layer ghost; Layers SHALL hold Next Layer, Previous Layer and Layer Names…; Position SHALL hold Edit Position…, Move to Pointer, the anchor grid, Screen and Reset Position; Appearance SHALL hold Opacity, Size, Ripples and Colour Mode; Keyboard SHALL hold Reload Layout, Pause or Resume, Hide When Unplugged, the Live keys item and Lock Keyboard on Quit. Every item keeps its title, its setting and its shortcut label. The structure SHALL be defined as plain values that carry a one-line purpose for each item.

#### Scenario: Top level
- **WHEN** the menu is opened
- **THEN** its top-level entries are exactly the ones listed above, in that order

#### Scenario: Submenu contents
- **WHEN** each submenu is opened
- **THEN** it contains exactly the items listed for it

#### Scenario: Every item has a purpose
- **WHEN** the menu structure is read as data
- **THEN** every item has a non-empty purpose line

#### Scenario: No developer items
- **WHEN** a release build's menu, windows and accessibility labels are searched
- **THEN** none mentions tests, fixtures, spikes, raw status strings or hex

### Requirement: First-run welcome
On the first launch with no stored welcome flag the app SHALL show a welcome card once. The card SHALL be a borderless window with a transparent, blurred background, not a titled dialog or alert. It SHALL explain what the app does, that the keyboard must be connected once to read its layout, and that Live keys is optional, needs a one-time hold of two keys to unlock and never writes to the keymap. Closing it with Get Started or Esc SHALL store the flag, after which the overlay is shown as usual. The welcome SHALL NOT be shown again unless the user reopens it from About, and reopening MUST NOT change the flag. Showing it MUST NOT start a timer or animation.

#### Scenario: Fresh profile
- **WHEN** the app starts with no stored welcome flag
- **THEN** the welcome card is shown and the overlay is available behind it

#### Scenario: Closed once
- **WHEN** the user closes the welcome with Get Started or Esc
- **THEN** the flag is stored and the next launch shows no welcome

#### Scenario: Not a dialog
- **WHEN** the welcome window is inspected
- **THEN** it is borderless, non-opaque with a clear window background, and has no title bar

#### Scenario: Reopen from About
- **WHEN** the user presses Welcome in About
- **THEN** the welcome card is shown and the stored flag is unchanged

### Requirement: Empty state
While no layout is cached, the menu status area SHALL add a disabled line telling the user to connect the keyboard once, and the overlay SHALL keep its existing placeholder.

#### Scenario: No layout yet
- **WHEN** the menu is opened with no cached layout
- **THEN** it shows the connect-once line and the overlay shows the placeholder

#### Scenario: Layout cached
- **WHEN** a layout is cached
- **THEN** the connect-once line is not shown

### Requirement: About window
About Cornix Ghost SHALL open a borderless, transparent-background card showing the app icon, name, version, a link to the project page, the licence notices of Voyager Ghost (MIT, Tomas Bulva) and Cornix Ghost (MIT, ttdua), and a Welcome button. It SHALL close with a button or Esc.

#### Scenario: About content
- **WHEN** About is opened
- **THEN** it shows the name, the version, the project link and both licence notices

#### Scenario: About closes
- **WHEN** the user presses Esc
- **THEN** the card closes

### Requirement: Update link
Check for Updates… SHALL open the project's GitHub Releases page in the default browser. The app MUST NOT make a network request itself, MUST NOT compare versions and MUST NOT run a background check.

#### Scenario: Open releases
- **WHEN** the user chooses Check for Updates…
- **THEN** the default browser opens `https://github.com/ttdua/cornix-ghost/releases`

#### Scenario: No network from the app
- **WHEN** the app runs idle
- **THEN** it opens no network connection

### Requirement: Launch at Login
Launch at Login SHALL toggle the app's `SMAppService` main-app login item, show a check while enabled, be shown only when the app runs from a `.app` bundle, and report a failure in an alert.

#### Scenario: Enable
- **WHEN** the user chooses Launch at Login while it is off
- **THEN** the login item is registered and the item is checked

#### Scenario: Failure
- **WHEN** registering fails
- **THEN** an alert shows the error and the item stays unchecked

### Requirement: Accessibility labels
The menu-bar item, the welcome card, the About card and their buttons SHALL have accessibility labels, and user-facing text SHALL NOT use unexplained abbreviations.

#### Scenario: Status item label
- **WHEN** the menu-bar item's accessibility label is read
- **THEN** it is "Cornix Ghost"

#### Scenario: Card controls
- **WHEN** the buttons and the icon of the cards are inspected
- **THEN** each has an accessibility label
