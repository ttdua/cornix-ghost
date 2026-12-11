# Polish app UX Implementation Plan

> Executed via `/opsx-apply`, which chooses the executor.
> Spec reference: this change's `specs/` and `design.md`.

**Goal:** Cornix Ghost shows a grouped, user-facing menu, a one-time borderless welcome, About, update link and launch at login.

**Architecture:** A pure `MenuLayout` describes the menu; `AppDelegate` renders it. Welcome and About are SwiftUI views in a shared borderless transparent `CardWindow` (NSPanel). A `hasSeenWelcome` setting gates the welcome.

**Tech Stack:** Swift 5 mode, AppKit, SwiftUI, ServiceManagement, Swift Testing, SwiftPM.

---

## Contracts

| Name | new / modified | Shape | public |
|---|---|---|---|
| `MenuLayout` | new | `enum MenuLayout { enum ItemID: Hashable { connectionStatus, layoutDate, connectOnce, showGhost, resetLayer, displayMenu, layersMenu, positionMenu, appearanceMenu, keyboardMenu, display(DisplayMode), baseGhost, nextLayer, previousLayer, layerNames, editPosition, moveToPointer, anchorGrid, screen, resetPosition, opacity, size, ripples, colourMode, reloadLayout, pause, hideWhenUnplugged, liveKeys, lockKeyboardOnQuit, shortcuts, launchAtLogin, checkUpdates, about, quit }; enum Entry { case info(id:title:purpose:) /* disabled status line */, item(id:title:purpose:), submenu(title:purpose:id:children:), separator /* no text */ }; static func topLevel(hasLayout: Bool) -> [Entry] }`; titles from `MenuTitles` | no |
| `MenuLayout.connectOnceLine` | new | `static let connectOnceLine = "Connect the keyboard once to load its layout"` | no |
| `AppInfo.releasesURL` | new | `static let releasesURL: URL` = `https://github.com/ttdua/cornix-ghost/releases`; `AppInfo` moved to `Sources/CornixGhost/AppInfo.swift` | no |
| `AppInfo.licenceNotices` | new | `static let licenceNotices: [String]` (Voyager Ghost MIT Tomas Bulva, Cornix Ghost MIT ttdua) | no |
| `Settings.hasSeenWelcome` | new | `@Published var hasSeenWelcome: Bool` persisted under key `hasSeenWelcome`, default `false` | no |
| `CardWindow` | new | `final class CardWindow: NSPanel` borderless, `isOpaque = false`, `backgroundColor = .clear`, `canBecomeKey = true`, Esc closes | no |
| `WelcomeView`, `AboutView` | new | SwiftUI views; `WelcomeView(onDone: () -> Void)`, `AboutView(onWelcome: () -> Void, onClose: () -> Void)` | no |

---

## Task 1: Menu structure as data — implements 1

**Covers:** 1.1, 1.2, 1.3
**Difficulty:** Normal
**Blocked by:** none

Files: create `Sources/CornixGhost/MenuLayout.swift`, `Tests/CornixGhostTests/MenuLayoutTests.swift`; modify `Sources/CornixGhost/AppDelegate.swift` (AppInfo only), `Sources/CornixGhost/MenuTitles.swift`.

- [ ] **Step 1:** Write `MenuLayoutTests`: top-level titles and order equal the spec list; each submenu's children titles equal the spec; every entry has a non-empty purpose; `topLevel(hasLayout: false)` contains `connectOnceLine`, `true` does not. Run `swift test --filter MenuLayoutTests`: fails.
- [ ] **Step 2:** Implement `MenuLayout` (titles reuse `MenuTitles` and `KeyboardMenu` titles; Display children come from `DisplayMenu`). Run tests: pass.
- [ ] **Step 3:** Add `AppInfo.releasesURL` and `licenceNotices`; a test checks the URL string and that both notices name their holder.
- [ ] **Step 4:** `swift build` with zero warnings; commit `feat: describe the grouped menu as data`.

---

## Task 2: Render the grouped menu — implements 2

**Covers:** 2.1, 2.2, 2.3
**Difficulty:** Normal
**Blocked by:** Task 1

Files: modify `Sources/CornixGhost/AppDelegate.swift`, `Sources/CornixGhost/KeyboardMenu.swift`.

- [ ] **Step 1:** Update `KeyboardMenuTests`/`LiveMenuTests` expectations only where they assert the flat order; the item titles stay.
- [ ] **Step 2:** Rebuild `menuNeedsUpdate` from `MenuLayout.topLevel`: Layers, Position, Appearance, Keyboard submenus reuse the existing builders (`positionMenu`, `screenMenu`, `colourModeMenu`, `numberMenu`) and actions; Position gains Edit Position… and Move to Pointer.
- [ ] **Step 3:** Add `@objc openReleases` calling `NSWorkspace.shared.open(AppInfo.releasesURL)` and `@objc openAbout` (stub calls task 3's window once present); keep Launch at Login `.app`-only with the existing alert.
- [ ] **Step 4:** Set `statusItem.button?.setAccessibilityLabel("Cornix Ghost")` and `toolTip`.
- [ ] **Step 5:** `swift build && swift test`; run the app by hand and open every submenu; commit `feat: group the status menu by function`.

---

## Task 3: Borderless cards: welcome and About — implements 3

**Covers:** 3.1, 3.2, 3.3, 3.4, 3.5
**Difficulty:** Hard
**Blocked by:** Task 1

Files: create `Sources/CornixGhost/CardWindow.swift`, `Sources/CornixGhost/WelcomeView.swift`, `Sources/CornixGhost/AboutView.swift`; modify `Sources/CornixGhost/Settings.swift`, `Tests/CornixGhostTests/SettingsTests.swift`, `Sources/CornixGhost/AppDelegate.swift` (launch hook and window controllers).

- [ ] **Step 1:** Test `hasSeenWelcome` default false and persistence in `SettingsTests`; fail, then add the key and property; pass.
- [ ] **Step 2:** Test a pure helper `Welcome.shouldShow(hasSeen:)` and `Welcome.closed(settings:)` storing the flag; implement.
- [ ] **Step 3:** Implement `CardWindow` (borderless, clear, blur `NSVisualEffectView`, rounded corners, `canBecomeKey`, `cancelOperation` closes) and a test that its style mask has no `.titled` and `isOpaque == false`.
- [ ] **Step 4:** Implement `WelcomeView` (three short blocks, Get Started) and `AboutView` (icon from `IconRenderer`, name, `AppInfo.version`, project link, `licenceNotices`, Welcome and Close); add accessibility labels.
- [ ] **Step 5:** In `AppDelegate.applicationDidFinishLaunching`, show the welcome while `!hasSeenWelcome`; wire `openAbout` and the Welcome button (does not touch the flag).
- [ ] **Step 6:** Fresh-profile run by hand (`defaults delete dev.ttdua.cornix-ghost`): welcome, then overlay; Esc closes; check no timer started. Commit `feat: first-run welcome and About cards`.

---

## Task 4: Wording audit and docs — implements 4

**Covers:** 4.1, 4.2, 4.3, 4.4
**Difficulty:** Normal
**Blocked by:** Task 2, Task 3

Files: modify `Sources/CornixGhost/ShortcutsWindow.swift`, `Sources/CornixGhost/LayerNamesWindow.swift`, `Sources/CornixGhost/GhostVisibility.swift` (only if wording changes), `README.md`; no code under Resources unless an icon size is wrong.

- [ ] **Step 1:** `rg -i 'fixture|spike|test|hex|debug' Sources/` and read the user-visible strings; fix any that reach the UI; run the bundle check on the built app for the same terms.
- [ ] **Step 2:** Update README (welcome, About, updates link, grouped menu).
- [ ] **Step 3:** Run `scripts/render-icon.sh`; view the icon sizes and menu-bar image; fix `Icon.swift` only if a size is wrong.
- [ ] **Step 4:** `swift build` (zero warnings), `swift test`, `./scripts/build-app.sh`; launch and check `footprint <pid>` under 30 MiB and CPU about 0 % after a minute idle.
- [ ] **Step 5:** Write the item/purpose checklist (from `MenuLayout`) for verify; commit `docs: wording audit and README`.

---

## Scenario → test

- Top level → `MenuLayoutTests.topLevelOrder`, `topLevelSeparators`
- Submenu contents, No device UI → `MenuLayoutTests.submenuContents`, `LiveMenuTests.keyboardItemsAreExactlyTheAllowedOnes`
- Every item has a purpose → `MenuLayoutTests.everyItemHasPurpose`
- No developer items → `MenuLayoutTests.noDeveloperWording`, `CardTests.textMentionsOnlyPlainWords`, `rg` check in Task 4
- Fresh profile → `CardTests.welcomeShowsOnlyUntilSeen`, `WelcomeSettingsTests.hasSeenWelcomeDefaultsFalseAndPersists`, manual fresh-profile run
- Closed once → `CardTests.closingStoresTheFlag`, `everyClosePathStoresTheFlag`
- Not a dialog → `CardTests.cardWindowIsBorderlessAndClear`
- Reopen from About → `CardTests.reopeningFromAboutLeavesTheFlagAlone`
- No layout yet / Layout cached → `MenuLayoutTests.connectOnceLine`
- About content → `AppInfoTests.licenceNoticesNameBothHolders`, `CardTests.textMentionsOnlyPlainWords`, manual
- About closes → `CardTests.everyClosePathStoresTheFlag` (cancelOperation path)
- Open releases / Update link only opens the browser → `AppInfoTests.releasesURL`; manual click
- No network from the app → `rg 'URLSession|URLRequest' Sources/` returns nothing
- No network or HID / Source grep → `rg -i 'oryx|keymapp|voyager|zsa|navigator|trackball' Sources/` hits only the credit comment and the About notice
- Enable / Failure (Launch at Login) → manual on the built app (`SMAppService` cannot run in tests)
- Status item label, Card controls → `CardTests.accessibilityLabelsExist` (constants); labels applied by hand in VoiceOver
