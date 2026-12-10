import AppKit
import Carbon.HIToolbox
import Foundation

/// A key plus Carbon modifier flags (cmdKey, shiftKey, optionKey, controlKey).
struct Shortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt32
    /// What the key prints without modifiers ("E", "=", "F19"), saved when it was recorded.
    var keyName: String

    var title: String {
        let mods: String
        switch modifiers {
        case Hyper.hyper: mods = "Hyper "
        case Hyper.meh: mods = "Meh "
        default:
            mods = [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")]
                .filter { modifiers & UInt32($0.0) != 0 }.map(\.1).joined()
        }
        return mods + keyName
    }

    /// The same key on Hyper (⇧⌃⌥⌘).
    var onHyper: Shortcut { Shortcut(keyCode: keyCode, modifiers: Hyper.hyper, keyName: keyName) }

    static func hyper(_ keyCode: Int, _ name: String) -> Shortcut {
        Shortcut(keyCode: UInt32(keyCode), modifiers: Hyper.hyper, keyName: name)
    }

    /// Turns a recorded key press into a shortcut. Nil when it needs a modifier and has none.
    init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var mods: UInt32 = 0
        if flags.contains(.command) { mods |= UInt32(cmdKey) }
        if flags.contains(.shift) { mods |= UInt32(shiftKey) }
        if flags.contains(.option) { mods |= UInt32(optionKey) }
        if flags.contains(.control) { mods |= UInt32(controlKey) }
        let code = Int(event.keyCode)
        let name = Self.specialKeys[code] ?? event.characters(byApplyingModifiers: [])?.uppercased() ?? "?"
        // Plain letters would fire while typing; only function keys may go without a modifier.
        guard mods != 0 || Self.functionKeys.contains(code) else { return nil }
        self.init(keyCode: UInt32(code), modifiers: mods, keyName: name.trimmingCharacters(in: .whitespaces).isEmpty ? "Space" : name)
    }

    init(keyCode: UInt32, modifiers: UInt32, keyName: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyName = keyName
    }

    private static let functionKeys: Set<Int> = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
        kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ]

    private static let specialKeys: [Int: String] = {
        var names: [Int: String] = [
            kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
            kVK_Escape: "Esc", kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_Home: "Home", kVK_End: "End", kVK_PageUp: "Page Up", kVK_PageDown: "Page Down",
        ]
        let fKeys = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
                     kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
        for (n, code) in fKeys.enumerated() { names[code] = "F\(n + 1)" }
        return names
    }()
}

/// ZSA's Hyper and Meh modifiers: keys made of all modifiers at once, so shortcuts on them
/// don't clash with other apps. Oryx has HYPR and MEH keycodes for them.
enum Hyper {
    static let hyper = UInt32(shiftKey | controlKey | optionKey | cmdKey)
    static let meh = UInt32(shiftKey | controlKey | optionKey)
}

/// Everything a shortcut can do. The order is the order in the Shortcuts window.
enum HotkeyAction: String, CaseIterable, Codable {
    case toggleGhost, editPosition, snapToPointer, opacityUp, opacityDown, sizeUp, sizeDown, nextDisplayMode

    var title: String {
        switch self {
        case .toggleGhost: return "Show or hide the ghost"
        case .editPosition: return "Edit Position"
        case .snapToPointer: return "Move to the pointer"
        case .opacityUp: return "More opaque"
        case .opacityDown: return "More transparent"
        case .sizeUp: return "Larger"
        case .sizeDown: return "Smaller"
        case .nextDisplayMode: return "Next display mode"
        }
    }

    var detail: String {
        switch self {
        case .toggleGhost: return "Tap to show or hide, hold to peek"
        case .editPosition: return "Drag to move, scroll to resize; press again to lock"
        case .snapToPointer: return "Centres the ghost on the mouse pointer"
        case .opacityUp, .opacityDown: return "In steps of 10%"
        case .sizeUp, .sizeDown: return "In steps of 10%"
        case .nextDisplayMode: return "Full layout, off-base layers, light shows, HUD"
        }
    }

    var defaultShortcut: Shortcut? {
        switch self {
        case .toggleGhost: return Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(controlKey | optionKey | cmdKey), keyName: "G")
        case .editPosition: return .hyper(kVK_ANSI_E, "E")
        case .snapToPointer: return .hyper(kVK_ANSI_F, "F")
        case .opacityUp: return .hyper(kVK_ANSI_Equal, "=")
        case .opacityDown: return .hyper(kVK_ANSI_Minus, "-")
        case .sizeUp: return .hyper(kVK_ANSI_RightBracket, "]")
        case .sizeDown: return .hyper(kVK_ANSI_LeftBracket, "[")
        case .nextDisplayMode: return .hyper(kVK_ANSI_D, "D")
        }
    }

    /// Hotkey IDs start at 1; 0 is not a valid Carbon hotkey ID.
    var hotkeyID: UInt32 { UInt32((Self.allCases.firstIndex(of: self) ?? 0) + 1) }
}

/// The show/hide shortcut used to be picked from these. Only read to carry an old choice over.
enum HotkeyPreset: String {
    case controlOptionCommandG, optionCommandG, controlOptionSpace, hyperG, mehG, f19, off

    var shortcut: Shortcut? {
        switch self {
        case .controlOptionCommandG: return HotkeyAction.toggleGhost.defaultShortcut
        case .optionCommandG: return Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: UInt32(optionKey | cmdKey), keyName: "G")
        case .controlOptionSpace: return Shortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | optionKey), keyName: "Space")
        case .hyperG: return .hyper(kVK_ANSI_G, "G")
        case .mehG: return Shortcut(keyCode: UInt32(kVK_ANSI_G), modifiers: Hyper.meh, keyName: "G")
        case .f19: return Shortcut(keyCode: UInt32(kVK_F19), modifiers: 0, keyName: "F19")
        case .off: return nil
        }
    }
}

/// System-wide shortcuts through Carbon's RegisterEventHotKey (no permissions needed).
/// Reports both press and release so the show/hide shortcut can tell a tap from a hold.
final class HotkeyManager {
    var onAction: ((HotkeyAction, _ pressed: Bool) -> Void)?
    /// Shortcuts another app already holds, so the Shortcuts window can say so.
    private(set) var failed: Set<HotkeyAction> = []

    private static let signature = OSType(0x5647_4854) // 'VGHT'
    private var refs: [UInt32: EventHotKeyRef] = [:]
    private var handlerRef: EventHandlerRef?

    deinit {
        unregisterAll()
        if let handlerRef { RemoveEventHandler(handlerRef) }
    }

    func register(_ shortcuts: [HotkeyAction: Shortcut]) {
        unregisterAll()
        installHandlerIfNeeded()
        failed = []
        for action in HotkeyAction.allCases {
            guard let shortcut = shortcuts[action] else { continue }
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: action.hotkeyID)
            let status = RegisterEventHotKey(shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                refs[action.hotkeyID] = ref
            } else {
                failed.insert(action)
                Log.debug("RegisterEventHotKey(\(shortcut.title) for \(action.rawValue)) failed: \(status)")
            }
        }
    }

    func unregisterAll() {
        for ref in refs.values { UnregisterEventHotKey(ref) }
        refs = [:]
    }

    fileprivate func handle(id: UInt32, pressed: Bool) {
        guard let action = HotkeyAction.allCases.first(where: { $0.hotkeyID == id }) else { return }
        onAction?(action, pressed)
    }

    private func installHandlerIfNeeded() {
        guard handlerRef == nil else { return }
        var specs = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        let context = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                           nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            guard status == noErr, hotKeyID.signature == HotkeyManager.signature else { return OSStatus(eventNotHandledErr) }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(context).takeUnretainedValue()
            switch Int(GetEventKind(event)) {
            case kEventHotKeyPressed: manager.handle(id: hotKeyID.id, pressed: true)
            case kEventHotKeyReleased: manager.handle(id: hotKeyID.id, pressed: false)
            default: break
            }
            return noErr
        }, specs.count, &specs, context, &handlerRef)
    }
}
