# Cornix Ghost: notes for agents

macOS menu-bar overlay for the Cornix LP (Vial firmware), forked from Voyager Ghost (MIT). Design:
`docs/design.md`. Specs and changes: `openspec/`. Constraints for every change: `openspec/config.yaml`.

## Build, run, check

```sh
swift build                  # zero warnings
swift test                   # Swift Testing; XCTest needs full Xcode, which is not required here
./scripts/build-app.sh       # build/Cornix Ghost.app, arm64-only, ad-hoc signed
./scripts/render-icon.sh     # regenerate Resources/AppIcon.{icns,png}, MenuBarIcon.png from Icon.swift
```

## Rules

- Swift 5 language mode, macOS 14 minimum, SwiftPM, AppKit + SwiftUI, no third-party dependencies.
- Performance budget: idle under 30 MiB (`footprint <pid>`) and ~0 % CPU; no timers, polling or animation
  while nothing changes; HID work off the main thread.
- Never write to the keyboard's keymap; never touch the keyboard while Entropy (`com.ergohaven.entropy`) runs.
- Keep Voyager Ghost's MIT notice next to ours in `LICENSE`. Cornix Studio is GPL-2.0: protocol facts only,
  copy no code.
- The app icon is drawn in `Icon.swift`; do not use SF Symbols for it.
