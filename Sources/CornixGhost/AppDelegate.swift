import AppKit
import Combine
import ServiceManagement

enum AppInfo {
    static let name = "Cornix Ghost"
    static let bundleID = "dev.ttdua.cornix-ghost"
    /// Folder name under ~/Library/Application Support.
    static let supportDirectoryName = "CornixGhost"
    static let projectURL = URL(string: "https://gitlab.com/tbulva/voyager-ghost")!
    static let releasesURL = URL(string: "https://gitlab.com/tbulva/voyager-ghost/-/releases")!
    /// The update check Worker (worker/). cross/crates/core/src/update.rs has the same address.
    static let updateCheckURL = URL(string: "https://voyager-ghost.tbulva.workers.dev/v1/latest")!
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings.shared
    private lazy var model = GhostModel(settings: settings)
    private lazy var updates = UpdateChecker(settings: settings)
    private var overlay: OverlayController!
    private var statusItem: NSStatusItem!
    private let hotkey = HotkeyManager()
    private var hotkeyDownAt: Date?
    private lazy var shortcutsWindow = ShortcutsWindowController(
        settings: settings,
        pause: { [weak self] paused in
            guard let self else { return }
            if paused { self.hotkey.unregisterAll() } else { self.hotkey.register(self.settings.shortcuts) }
        },
        failed: { [weak self] in self?.hotkey.failed ?? [] })
    private var bag = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        overlay = OverlayController(model: model, settings: settings)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu

        model.$currentLayer.combineLatest(model.$connection)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] layer, connection in self?.updateStatusButton(layer: layer, connection: connection) }
            .store(in: &bag)

        hotkey.onAction = { [weak self] action, pressed in self?.perform(action, pressed: pressed) }
        settings.$shortcuts
            .sink { [weak self] shortcuts in self?.hotkey.register(shortcuts) }
            .store(in: &bag)

        model.start()
        updates.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.handBackOnQuit()
    }

    // MARK: Shortcuts

    private func perform(_ action: HotkeyAction, pressed: Bool) {
        if action == .toggleGhost {
            if pressed { hotkeyPressed() } else { hotkeyReleased() }
            return
        }
        guard pressed else { return }
        Log.debug("Shortcut: \(action.rawValue)")
        switch action {
        case .toggleGhost: break
        case .editPosition: model.isEditing.toggle()
        case .snapToPointer: overlay.snapToPointer()
        case .opacityUp: stepOpacity(by: 0.1)
        case .opacityDown: stepOpacity(by: -0.1)
        case .sizeUp: stepScale(by: 0.1)
        case .sizeDown: stepScale(by: -0.1)
        case .nextDisplayMode:
            let modes = DisplayMode.allCases
            let next = modes[((modes.firstIndex(of: settings.displayMode) ?? 0) + 1) % modes.count]
            settings.displayMode = next
            model.markActive()
        }
    }

    private func stepOpacity(by step: Double) {
        settings.opacity = (min(max(settings.opacity + step, 0.1), 1.0) * 20).rounded() / 20
        model.markActive() // undim, so the change is visible
    }

    private func stepScale(by step: Double) {
        let range = OverlayController.scaleRange
        settings.scale = (min(max(settings.scale + step, range.lowerBound), range.upperBound) * 20).rounded() / 20
        model.markActive()
    }

    private func shortcutLabel(_ action: HotkeyAction) -> String {
        settings.shortcuts[action].map { "  (\($0.title))" } ?? ""
    }

    // MARK: Show/hide shortcut: tap toggles the ghost, hold peeks at it

    private func hotkeyPressed() {
        guard hotkeyDownAt == nil else { return } // ignore auto-repeat
        hotkeyDownAt = Date()
        model.isPeeking = true
        model.markActive()
    }

    private func hotkeyReleased() {
        let held = Date().timeIntervalSince(hotkeyDownAt ?? Date())
        hotkeyDownAt = nil
        model.isPeeking = false
        if held < 0.35 { settings.ghostVisible.toggle() }
        Log.debug(String(format: "Hotkey held %.2fs, ghost visible: %@", held, settings.ghostVisible ? "yes" : "no"))
    }

    // MARK: Status item

    private func updateStatusButton(layer: Int, connection: GhostModel.Connection) {
        guard let button = statusItem.button else { return }
        if button.image == nil { button.image = IconRenderer.menuBarImage() }
        button.imagePosition = .imageLeading
        button.title = (connection == .connected && layer != 0) ? " \(layer)" : ""
        button.appearsDisabled = connection != .connected
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let version = updates.availableVersion {
            menu.addItem(item("Update Available: Cornix Ghost \(version)…", #selector(openUpdate)))
            menu.addItem(.separator())
        }

        // Status
        menu.addItem(info(connectionLine))
        menu.addItem(info("Layout: \(model.layoutStatus)"))
        if model.connection == .connected {
            menu.addItem(info("Layer: \(model.currentLayerTitle) (\(model.currentLayer))"))
        }
        addKeymappItems(to: menu)

        // Ghost
        menu.addItem(.separator())
        let show = item("Show Ghost", #selector(toggleVisible), on: settings.ghostVisible)
        if let shortcut = settings.shortcuts[.toggleGhost] { show.title = "Show Ghost  (\(shortcut.title): tap toggles, hold peeks)" }
        menu.addItem(show)
        menu.addItem(item((model.isEditing ? "Lock Position" : "Edit Position…") + shortcutLabel(.editPosition),
                          #selector(toggleEditing)))
        menu.addItem(item("Move to Pointer" + shortcutLabel(.snapToPointer), #selector(snapToPointer)))
        menu.addItem(item("Hide When Unplugged", #selector(toggleHideWhenUnplugged), on: settings.hideWhenUnplugged))
        menu.addItem(displayMenu())
        menu.addItem(appearanceMenu())
        menu.addItem(trackballMenu())
        menu.addItem(item("Shortcuts…", #selector(openShortcuts)))

        // Keyboard & layout
        menu.addItem(.separator())
        menu.addItem(keyboardMenu())
        menu.addItem(layoutMenu())

        // App
        menu.addItem(.separator())
        if Bundle.main.bundleURL.pathExtension == "app" {
            menu.addItem(item("Launch at Login", #selector(toggleLoginItem), on: SMAppService.mainApp.status == .enabled))
        }
        let updateChecks = item("Check for Updates Daily", #selector(toggleUpdateChecks), on: settings.checkForUpdates)
        updateChecks.toolTip = "Once a day, asks for the newest version. Sends only \"macOS\" and this version "
            + "number, which are counted per day. Nothing else is sent or stored."
        menu.addItem(updateChecks)
        menu.addItem(item("Cornix Ghost \(AppInfo.version): Releases & Help…", #selector(openReleases)))
        menu.addItem(item("Quit Cornix Ghost", #selector(quit), key: "q"))
    }

    private var connectionLine: String {
        switch model.connection {
        case .connected: return "● Live: connected to \(model.geometry.name)"
        case .busy: return "Keymapp is holding the keyboard"
        case .searching: return "Looking for a ZSA keyboard…"
        case .paused: return model.keymapp == .handedBack ? "Keyboard handed back to Keymapp" : "Paused: keyboard released"
        case .failed(let message): return "Connection error: \(message)"
        }
    }

    private func addKeymappItems(to menu: NSMenu) {
        switch model.keymapp {
        case .tookOver:
            menu.addItem(info("Keymapp let go of the keyboard; it gets it back when you quit"))
            menu.addItem(item("Hand Keyboard Back to Keymapp", #selector(handBack)))
        case .handedBack:
            menu.addItem(item("Take Keyboard Back from Keymapp", #selector(takeOver)))
        case .holdsKeyboard:
            menu.addItem(item("Take Keyboard from Keymapp", #selector(takeOver)))
        case .error(let message):
            menu.addItem(info("Keymapp: \(message)"))
            if model.connection == .busy { menu.addItem(item("Quit Keymapp and Connect", #selector(quitKeymapp))) }
        case .none:
            if model.connection == .busy {
                if KeymappAPI.isAvailable {
                    menu.addItem(item("Take Keyboard from Keymapp", #selector(takeOver)))
                } else {
                    menu.addItem(info("Tip: enable the API in Keymapp's settings for a smooth handoff"))
                    menu.addItem(item("Quit Keymapp and Connect", #selector(quitKeymapp)))
                }
            }
        }
    }

    private func displayMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Display", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for mode in DisplayMode.allCases {
            let entry = item(mode.title, #selector(setDisplayMode(_:)), on: settings.displayMode == mode)
            entry.representedObject = mode.rawValue
            sub.addItem(entry)
        }
        sub.addItem(.separator())
        sub.addItem(choiceMenu("Light Show Colors", LightShowPalette.allCases.map { ($0.title, $0.rawValue) },
                               current: settings.lightShowPalette.rawValue, action: #selector(setPalette(_:))))
        sub.addItem(item("Light Show Ripples", #selector(toggleRipples), on: settings.lightShowRipples))
        parent.submenu = sub
        return parent
    }

    private func appearanceMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Appearance", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.addItem(numberMenu("Opacity", [("30%", 0.3), ("50%", 0.5), ("70%", 0.7), ("85%", 0.85), ("100%", 1.0)],
                               current: settings.opacity, action: #selector(setOpacity(_:))))
        // The same sizes as the Linux and Windows version (cross/crates/core/src/config.rs).
        let sizes: [(String, Double)] = [
            ("Small (75%)", 0.75), ("Medium (100%)", 1.0), ("Large (130%)", 1.3), ("Extra Large (160%)", 1.6),
            ("Huge (200%)", 2.0), ("Giant (250%)", 2.5), ("Maximum (300%)", 3.0),
        ]
        sub.addItem(numberMenu("Size", sizes, current: settings.scale, action: #selector(setScale(_:))))
        sub.addItem(item("Dim on Base Layer When Idle", #selector(toggleDim), on: settings.dimWhenIdle))
        sub.addItem(item("Show Hold Actions", #selector(toggleHold), on: settings.showHoldLabels))
        sub.addItem(item("Show LED Colors", #selector(toggleLED), on: settings.showLEDColors))
        sub.addItem(item("Show Combos", #selector(toggleCombos), on: settings.showCombos))
        sub.addItem(.separator())
        sub.addItem(positionMenu())
        sub.addItem(screenMenu())
        parent.submenu = sub
        return parent
    }

    /// The nine places on the screen as a grid, like the screen itself.
    private func positionMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Position", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        let grid = NSMenuItem()
        grid.view = AnchorGridView(current: overlay.placement.menuAnchor) { [weak self] anchor in
            self?.overlay.setAnchor(anchor)
        }
        sub.addItem(grid)
        sub.addItem(.separator())
        sub.addItem(item("Reset Position", #selector(resetPosition)))
        parent.submenu = sub
        return parent
    }

    /// The screen the ghost sticks to. One that is disconnected stays chosen, so the ghost goes
    /// back to it when it returns.
    private func screenMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Screen", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        let chosen = settings.screenID
        sub.addItem(item("Main Display", #selector(setScreen(_:)), on: chosen == nil))
        sub.addItem(.separator())
        let screens = overlay.screens
        for screen in screens {
            let entry = item(screen.name, #selector(setScreen(_:)), on: chosen == screen.id)
            entry.representedObject = screen.id
            sub.addItem(entry)
        }
        if let chosen, !screens.contains(where: { $0.id == chosen }) {
            let away = info("\(settings.screenName ?? "Chosen screen") (disconnected)")
            away.state = .on
            sub.addItem(away)
        }
        parent.submenu = sub
        return parent
    }

    private func trackballMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Navigator", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.addItem(item("Show \(settings.navigatorModule.title)", #selector(toggleTrackball), on: settings.showTrackball))
        sub.addItem(choiceMenu("Module", NavigatorModule.allCases.map { ($0.title, $0.rawValue) },
                               current: settings.navigatorModule.rawValue, action: #selector(setNavigatorModule(_:))))
        sub.addItem(choiceMenu("Position", TrackballSide.allCases.map { ($0.title, $0.rawValue) },
                               current: settings.trackballSide.rawValue, action: #selector(setTrackballSide(_:))))
        sub.addItem(.separator())
        sub.addItem(item("Precise Detection (Input Monitoring)…", #selector(togglePreciseTrackball),
                         on: settings.preciseTrackball))
        if model.trackpadAttached {
            sub.addItem(info("Navigator trackpad detected"))
        }
        let companion = TrackballMonitor.companionRunning
        if companion {
            sub.addItem(info("Reading pointer events from ZSA's Navigator app"))
        }
        if settings.preciseTrackball && !model.trackballMonitor.isPrecise {
            sub.addItem(info("Precise Detection is waiting for Input Monitoring"))
        }
        sub.addItem(info(model.trackballMonitor.isPrecise
            ? "Reading the keyboard's mouse interface"
            : "Guessing from the mouse layer and drag-scroll keys"))
        if !companion && !model.trackballMonitor.isPrecise && !model.layoutHasMouseLayer {
            sub.addItem(info("No mouse layer: turn on Precise Detection to see it move"))
        }
        parent.submenu = sub
        return parent
    }

    private func keyboardMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Keyboard", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        if model.connection == .paused {
            sub.addItem(item("Resume Live Connection", #selector(togglePause)))
        } else {
            sub.addItem(item("Pause Live Connection", #selector(togglePause)))
        }
        sub.addItem(item("Reconnect", #selector(reconnect)))
        sub.addItem(.separator())
        sub.addItem(item("Take Over from Keymapp Automatically", #selector(toggleAutoTakeOver), on: settings.autoTakeOver))
        parent.submenu = sub
        return parent
    }

    private func layoutMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Layout", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.addItem(item("Reload Layout", #selector(reloadLayout), key: "r"))
        sub.addItem(item("Set Layout Link…", #selector(setLayoutLink)))
        if settings.layoutOverride != nil {
            sub.addItem(item("Use Layout Flashed on Keyboard", #selector(clearLayoutOverride)))
        }
        parent.submenu = sub
        return parent
    }

    private func info(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func item(_ title: String, _ action: Selector, on: Bool? = nil, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        if let on { item.state = on ? .on : .off }
        return item
    }

    private func numberMenu(_ title: String, _ options: [(String, Double)], current: Double, action: Selector) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (label, value) in options {
            let entry = item(label, action, on: abs(current - value) < 0.01)
            entry.representedObject = value
            sub.addItem(entry)
        }
        parent.submenu = sub
        return parent
    }

    private func choiceMenu(_ title: String, _ options: [(String, String)], current: String, action: Selector) -> NSMenuItem {
        let parent = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (label, value) in options {
            let entry = item(label, action, on: current == value)
            entry.representedObject = value
            sub.addItem(entry)
        }
        parent.submenu = sub
        return parent
    }

    // MARK: Actions

    @objc private func toggleVisible() { settings.ghostVisible.toggle() }
    @objc private func toggleEditing() { model.isEditing.toggle() }
    @objc private func toggleHideWhenUnplugged() { settings.hideWhenUnplugged.toggle() }
    @objc private func toggleDim() { settings.dimWhenIdle.toggle() }
    @objc private func toggleHold() { settings.showHoldLabels.toggle() }
    @objc private func toggleLED() { settings.showLEDColors.toggle() }
    @objc private func toggleCombos() { settings.showCombos.toggle() }
    @objc private func toggleRipples() { settings.lightShowRipples.toggle() }
    @objc private func toggleTrackball() { settings.showTrackball.toggle() }
    @objc private func toggleAutoTakeOver() { settings.autoTakeOver.toggle() }
    @objc private func resetPosition() { overlay.resetPosition() }
    @objc private func setScreen(_ sender: NSMenuItem) { overlay.setScreen(id: sender.representedObject as? String) }
    @objc private func reconnect() { model.hid.reconnect() }
    @objc private func reloadLayout() { model.reloadLayout() }
    @objc private func clearLayoutOverride() { model.setLayoutOverride(nil) }
    @objc private func takeOver() { model.takeOverFromKeymapp() }
    @objc private func handBack() { model.handBackToKeymapp() }
    @objc private func openReleases() { NSWorkspace.shared.open(AppInfo.releasesURL) }
    @objc private func toggleUpdateChecks() { settings.checkForUpdates.toggle() }

    @objc private func openUpdate() {
        guard let version = updates.availableVersion else { return }
        NSWorkspace.shared.open(AppInfo.releasesURL.appendingPathComponent("v\(version)"))
    }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func setOpacity(_ sender: NSMenuItem) {
        if let value = sender.representedObject as? Double { settings.opacity = value }
    }

    @objc private func setScale(_ sender: NSMenuItem) {
        if let value = sender.representedObject as? Double { settings.scale = value }
    }

    @objc private func setDisplayMode(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let mode = DisplayMode(rawValue: raw) {
            settings.displayMode = mode
            model.markActive()
        }
    }

    @objc private func setPalette(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let palette = LightShowPalette(rawValue: raw) {
            settings.lightShowPalette = palette
        }
    }

    @objc private func openShortcuts() { shortcutsWindow.show() }

    /// From the menu the pointer is up in the menu bar, so this puts the ghost at the top of that screen.
    @objc private func snapToPointer() { overlay.snapToPointer() }

    @objc private func setTrackballSide(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let side = TrackballSide(rawValue: raw) {
            settings.trackballSide = side
        }
    }

    @objc private func setNavigatorModule(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let module = NavigatorModule(rawValue: raw) {
            settings.navigatorModule = module
            settings.navigatorModuleChosen = true
        }
    }

    @objc private func togglePause() {
        model.hid.setPaused(model.connection != .paused)
    }

    @objc private func togglePreciseTrackball() {
        if settings.preciseTrackball {
            settings.preciseTrackball = false
            return
        }
        if TrackballMonitor.inputMonitoringGranted || TrackballMonitor.requestInputMonitoring() {
            settings.preciseTrackball = true
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Allow Input Monitoring"
        alert.informativeText = "To tell the Navigator apart from your Mac's own trackpad or mouse, Cornix Ghost reads the ZSA keyboard's "
            + "own mouse interface. macOS calls that Input Monitoring.\n\nTurn on Cornix Ghost in System Settings → "
            + "Privacy & Security → Input Monitoring, then choose this menu item again."
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn,
           let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc private func quitKeymapp() {
        let keymapp = NSWorkspace.shared.runningApplications.filter {
            $0.bundleURL?.lastPathComponent.lowercased() == "keymapp.app" || $0.localizedName?.lowercased() == "keymapp"
        }
        keymapp.forEach { $0.terminate() }
        // Keymapp needs a moment to let go of the device; the HID poll picks it up after that.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.model.hid.reconnect() }
    }

    @objc private func setLayoutLink() {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Oryx layout link"
        alert.informativeText = "Paste a link from configure.zsa.io, or just the layout ID. "
            + "Leave it empty to follow the layout flashed on the keyboard."
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 360, height: 24))
        field.placeholderString = "https://configure.zsa.io/voyager/layouts/XXXXX/latest/0"
        field.stringValue = settings.layoutOverride ?? ""
        alert.accessoryView = field
        alert.addButton(withTitle: "Use Layout")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        let text = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            model.setLayoutOverride(nil)
        } else if LayoutRef(userInput: text) != nil {
            model.setLayoutOverride(text)
        } else {
            let error = NSAlert()
            error.messageText = "That doesn't look like an Oryx layout link"
            error.informativeText = "Expected something like https://configure.zsa.io/voyager/layouts/AbC12/latest/0"
            error.runModal()
        }
    }

    @objc private func toggleLoginItem() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }
}
