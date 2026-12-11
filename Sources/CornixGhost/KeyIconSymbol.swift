/// SF Symbol names for `KeyIcon`; all exist on macOS 14. Nil for an icon that is drawn (`.bluetooth`).
enum KeyIconSymbol {
    static func name(for icon: KeyIcon) -> String? {
        switch icon {
        case .shift: return "shift"
        case .control: return "control"
        case .option: return "option"
        case .command: return "command"
        case .capsLock: return "capslock"
        case .backspace: return "delete.left"
        case .enter: return "return"
        case .tab: return "arrow.right.to.line"
        case .escape: return "escape"
        case .space: return "space"
        case .arrowUp: return "arrow.up"
        case .arrowDown: return "arrow.down"
        case .arrowLeft: return "arrow.left"
        case .arrowRight: return "arrow.right"
        case .playPause: return "playpause.fill"
        case .next: return "forward.fill"
        case .previous: return "backward.fill"
        case .stop: return "stop.fill"
        case .volumeUp: return "speaker.wave.3.fill"
        case .volumeDown: return "speaker.wave.1.fill"
        case .mute: return "speaker.slash.fill"
        case .brightnessUp: return "sun.max.fill"
        case .brightnessDown: return "sun.min.fill"
        case .eject: return "eject.fill"
        case .printScreen: return "camera.viewfinder"
        case .bluetooth: return nil
        case .power: return "power"
        case .mouse: return "computermouse"
        }
    }
}
