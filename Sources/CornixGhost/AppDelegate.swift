import AppKit
import Combine
import ServiceManagement

enum AppInfo {
    static let name = "Cornix Ghost"
    static let bundleID = "dev.ttdua.cornix-ghost"
    /// Folder name under ~/Library/Application Support.
    static let supportDirectoryName = "CornixGhost"
    static let projectURL = URL(string: "https://github.com/ttdua/cornix-ghost")!
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "dev"
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings.shared
    private lazy var model = GhostModel(settings: settings)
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
    private lazy var layerNamesWindow = LayerNamesWindowController(
        settings: settings, layerCount: { [weak self] in self?.model.layout?.layerCount ?? 10 })
    private var bag = Set<AnyCancellable>()
    private let transport = VialTransport()
    private var session: KeyboardSession?
    private var isManuallyPaused = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        overlay = OverlayController(model: model, settings: settings)
        startSession()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        statusItem.button?.image = IconRenderer.menuBarImage()

        hotkey.onAction = { [weak self] action, pressed in self?.perform(action, pressed: pressed) }
        settings.$shortcuts
            .sink { [weak self] shortcuts in self?.hotkey.register(shortcuts) }
            .store(in: &bag)
    }

    /// The session shows the last used layout first, then follows the keyboard. All HID work stays off the main thread.
    private func startSession() {
        let session = KeyboardSession(devices: transport, cache: .standard, entropy: WorkspaceEntropyWatcher()) { [model] update in
            switch update {
            case .state(let state): model.connection = state
            case .layout(let layout): model.layout = layout
            case .live: break // wired to the model in the live-keys UI task
            }
        }
        self.session = session
        session.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        session?.stop()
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
        case .nextLayer: model.step(by: 1)
        case .previousLayer: model.step(by: -1)
        case .baseLayer: model.resetLayer()
        }
    }

    private func stepOpacity(by step: Double) {
        settings.opacity = (min(max(settings.opacity + step, 0.1), 1.0) * 20).rounded() / 20
    }

    private func stepScale(by step: Double) {
        let range = OverlayController.scaleRange
        settings.scale = (min(max(settings.scale + step, range.lowerBound), range.upperBound) * 20).rounded() / 20
    }

    private func shortcutLabel(_ action: HotkeyAction) -> String {
        settings.shortcuts[action].map { "  (\($0.title))" } ?? ""
    }

    // MARK: Show/hide shortcut: tap toggles the ghost, hold peeks at it

    private func hotkeyPressed() {
        guard hotkeyDownAt == nil else { return } // ignore auto-repeat
        hotkeyDownAt = Date()
        model.isPeeking = true
    }

    private func hotkeyReleased() {
        let held = Date().timeIntervalSince(hotkeyDownAt ?? Date())
        hotkeyDownAt = nil
        model.isPeeking = false
        if held < 0.35 { settings.ghostVisible.toggle() }
        Log.debug(String(format: "Hotkey held %.2fs, ghost visible: %@", held, settings.ghostVisible ? "yes" : "no"))
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        // Keyboard
        menu.addItem(info(GhostVisibility.statusText(model.connection)))
        if let uid = model.layout?.uid, let date = LayoutCache.standard.date(uid: uid) {
            menu.addItem(info(LayoutDateFormatter.text(for: date)))
        }
        let reload = item("Reload Layout", #selector(reloadLayout))
        reload.isEnabled = GhostVisibility.reloadEnabled(model.connection)
        menu.addItem(reload)
        menu.addItem(item(isManuallyPaused ? "Resume" : "Pause", #selector(togglePause)))
        menu.addItem(item("Hide When Unplugged", #selector(toggleHideWhenUnplugged), on: settings.hideWhenUnplugged))
        menu.addItem(.separator())

        // Ghost
        let show = item("Show Ghost", #selector(toggleVisible), on: settings.ghostVisible)
        if let shortcut = settings.shortcuts[.toggleGhost] { show.title = "Show Ghost  (\(shortcut.title): tap toggles, hold peeks)" }
        menu.addItem(show)
        menu.addItem(item((model.isEditing ? "Lock Position" : "Edit Position…") + shortcutLabel(.editPosition),
                          #selector(toggleEditing)))
        menu.addItem(item("Next Layer" + shortcutLabel(.nextLayer), #selector(nextLayer)))
        menu.addItem(item("Previous Layer" + shortcutLabel(.previousLayer), #selector(previousLayer)))
        menu.addItem(item("Base Layer" + shortcutLabel(.baseLayer), #selector(baseLayer)))
        menu.addItem(item("Layer Names…", #selector(openLayerNames)))
        menu.addItem(item("Move to Pointer" + shortcutLabel(.snapToPointer), #selector(snapToPointer)))
        menu.addItem(displayMenu())
        menu.addItem(appearanceMenu())
        menu.addItem(item("Shortcuts…", #selector(openShortcuts)))

        // App
        menu.addItem(.separator())
        if Bundle.main.bundleURL.pathExtension == "app" {
            menu.addItem(item("Launch at Login", #selector(toggleLoginItem), on: SMAppService.mainApp.status == .enabled))
        }
        menu.addItem(item("Quit Cornix Ghost", #selector(quit), key: "q"))
    }

    private func displayMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Display", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for mode in DisplayMode.allCases {
            let entry = item(mode.title, #selector(setDisplayMode(_:)), on: settings.displayMode == mode)
            entry.representedObject = mode.rawValue
            sub.addItem(entry)
        }
        parent.submenu = sub
        return parent
    }

    private func appearanceMenu() -> NSMenuItem {
        let parent = NSMenuItem(title: "Appearance", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        sub.addItem(numberMenu("Opacity", [("30%", 0.3), ("50%", 0.5), ("70%", 0.7), ("85%", 0.85), ("100%", 1.0)],
                               current: settings.opacity, action: #selector(setOpacity(_:))))
        // Preset sizes.
        let sizes: [(String, Double)] = [
            ("Small (75%)", 0.75), ("Medium (100%)", 1.0), ("Large (130%)", 1.3), ("Extra Large (160%)", 1.6),
            ("Huge (200%)", 2.0), ("Giant (250%)", 2.5), ("Maximum (300%)", 3.0),
        ]
        sub.addItem(numberMenu("Size", sizes, current: settings.scale, action: #selector(setScale(_:))))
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

    // MARK: Actions

    @objc private func toggleVisible() { settings.ghostVisible.toggle() }
    @objc private func reloadLayout() { session?.reload() }
    @objc private func togglePause() {
        isManuallyPaused.toggle()
        session?.setPaused(isManuallyPaused)
    }
    @objc private func toggleHideWhenUnplugged() { settings.hideWhenUnplugged.toggle() }
    @objc private func toggleEditing() { model.isEditing.toggle() }
    @objc private func resetPosition() { overlay.resetPosition() }
    @objc private func setScreen(_ sender: NSMenuItem) { overlay.setScreen(id: sender.representedObject as? String) }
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
        }
    }

    @objc private func nextLayer() { model.step(by: 1) }
    @objc private func previousLayer() { model.step(by: -1) }
    @objc private func baseLayer() { model.resetLayer() }
    @objc private func openLayerNames() { layerNamesWindow.show() }
    @objc private func openShortcuts() { shortcutsWindow.show() }

    /// From the menu the pointer is up in the menu bar, so this puts the ghost at the top of that screen.
    @objc private func snapToPointer() { overlay.snapToPointer() }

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
