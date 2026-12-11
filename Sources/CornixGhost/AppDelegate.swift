import AppKit
import Combine
import ServiceManagement
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings.shared
    private lazy var model = GhostModel(settings: settings)
    private var overlay: OverlayController!
    private var statusItem: NSStatusItem!
    private let hotkey = HotkeyManager()
    private lazy var shortcutActions = ShortcutActions(
        model: model, settings: settings,
        snapToPointer: { [weak self] in self?.overlay.snapToPointer() },
        beginUnlock: { [weak self] in self?.session?.beginUnlock() })
    private let unlockPrompt = UnlockPromptState()
    private var suspension: SuspensionObserver?
    private lazy var shortcutsWindow = ShortcutsWindowController(
        settings: settings,
        pause: { [weak self] paused in
            guard let self else { return }
            if paused { self.hotkey.unregisterAll() } else { self.hotkey.register(self.settings.shortcuts) }
        },
        failed: { [weak self] in self?.hotkey.failed ?? [] })
    private lazy var layerNamesWindow = LayerNamesWindowController(
        settings: settings, layerCount: { [weak self] in self?.model.layout?.layerCount ?? 10 })
    private lazy var welcomeCard: CardController = CardController(
        size: NSSize(width: 440, height: 440),
        onClose: { [settings] in Welcome.closed(settings: settings) },
        content: { [weak self] in AnyView(WelcomeView { self?.welcomeCard.close() }) })
    private lazy var aboutCard: CardController = CardController(
        size: NSSize(width: 400, height: 380),
        content: { [weak self] in
            AnyView(AboutView(showWelcome: { self?.welcomeCard.show() }, close: { self?.aboutCard.close() }))
        })
    private var bag = Set<AnyCancellable>()
    private let transport = VialTransport()
    private var session: KeyboardSession?
    private var isManuallyPaused = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        overlay = OverlayController(model: model, settings: settings, unlock: unlockPrompt)
        startSession()
        startLiveUI()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        statusItem.button?.image = IconRenderer.menuBarImage()
        statusItem.button?.setAccessibilityLabel(CardText.statusItemLabel)
        statusItem.button?.toolTip = AppInfo.name

        hotkey.onAction = { [weak self] action, pressed in self?.shortcutActions.perform(action, pressed: pressed) }
        settings.$shortcuts
            .sink { [weak self] shortcuts in self?.hotkey.register(shortcuts) }
            .store(in: &bag)

        if Welcome.shouldShow(hasSeen: settings.hasSeenWelcome) { welcomeCard.show() }
    }

    /// The session shows the last used layout first, then follows the keyboard. All HID work stays off the main thread.
    private func startSession() {
        let session = KeyboardSession(devices: transport, cache: .standard, entropy: WorkspaceEntropyWatcher()) {
            [model, unlockPrompt] update in
            switch update {
            case .state(let state): model.connection = state
            case .layout(let layout): model.layout = layout
            case .live(let event):
                model.apply(event)
                unlockPrompt.apply(event)
            case .lockPending(let pending): model.lockPending = pending
            }
        }
        self.session = session
        session.start()
    }

    /// The polling suspension reasons (hidden, asleep, screen locked).
    private func startLiveUI() {
        suspension = SuspensionObserver(settings: settings, model: model) { [weak self] reason, on in
            self?.session?.setSuspended(reason, on)
        }
    }

    /// Leaves the keyboard unlocked unless Lock Keyboard on Quit is on (a running unlock countdown always ends with a
    /// lock); blocks at most 300 ms, the process exits next.
    func applicationWillTerminate(_ notification: Notification) {
        session?.stopForQuit(timeout: .milliseconds(300), lockKeyboard: settings.lockKeyboardOnQuit)
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        StatusMenuBuilder(target: self, context: .init(
            settings: settings, model: model, overlay: overlay, isManuallyPaused: isManuallyPaused,
            layoutDate: model.layout.flatMap { LayoutCache.standard.date(uid: $0.uid) },
            launchAtLoginEnabled: MenuLayout.showsLaunchAtLogin(bundleExtension: Bundle.main.bundleURL.pathExtension)
                && SMAppService.mainApp.status == .enabled)).populate(menu)
    }

    // MARK: Actions

    @objc func toggleVisible() { settings.ghostVisible.toggle() }
    @objc func reloadLayout() { session?.reload() }
    @objc func togglePause() {
        isManuallyPaused.toggle()
        session?.setPaused(isManuallyPaused)
    }
    @objc func toggleHideWhenUnplugged() { settings.hideWhenUnplugged.toggle() }
    @objc func toggleLockOnQuit() { settings.lockKeyboardOnQuit.toggle() }
    @objc func unlockLive() { session?.beginUnlock() }
    @objc func toggleEditing() { model.isEditing.toggle() }
    @objc func resetPosition() { overlay.resetPosition() }
    @objc func setScreen(_ sender: NSMenuItem) { overlay.setScreen(id: sender.representedObject as? String) }
    @objc func quit() { NSApp.terminate(nil) }

    @objc func setOpacity(_ sender: NSMenuItem) {
        if let value = sender.representedObject as? Double { settings.opacity = value }
    }

    @objc func setScale(_ sender: NSMenuItem) {
        if let value = sender.representedObject as? Double { settings.scale = value }
    }

    @objc func toggleRipples() { KeyEffectMenu.toggleRipples(settings: settings) }

    @objc func setColourMode(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let mode = KeyColorMode(rawValue: raw) {
            KeyEffectMenu.selectColourMode(mode, settings: settings)
        }
    }

    @objc func setDisplayMode(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let mode = DisplayMode(rawValue: raw) {
            settings.displayMode = mode
        }
    }

    @objc func toggleBaseGhost() { settings.showBaseGhost.toggle() }

    @objc func nextLayer() { model.step(by: 1) }
    @objc func previousLayer() { model.step(by: -1) }
    @objc func baseLayer() { model.resetLayer() }
    @objc func openLayerNames() { layerNamesWindow.show() }
    @objc func openShortcuts() { shortcutsWindow.show() }

    /// From the menu the pointer is up in the menu bar, so this puts the ghost at the top of that screen.
    @objc func snapToPointer() { overlay.snapToPointer() }

    @objc func checkForUpdates() { NSWorkspace.shared.open(AppInfo.releasesURL) }

    @objc func showAbout() { aboutCard.show() }

    @objc func toggleLoginItem() {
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
