#!/usr/bin/env bash
# Renders the app icon and menu-bar glyph from Sources/CornixGhost/Icon.swift:
#   Resources/AppIcon.icns   bundled into the .app by build-app.sh
#   Resources/AppIcon.png    1024×1024 app icon
#   Resources/MenuBarIcon.png 256×256 black template glyph (as used in the menu bar)
set -euo pipefail
cd "$(dirname "$0")/.."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

swift build -c release
"$(swift build -c release --show-bin-path)/CornixGhost" --render-icon "$TMP"

ICONSET="$TMP/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$TMP/AppIcon-1024.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$TMP/AppIcon-1024.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o Resources/AppIcon.icns

cp "$TMP/AppIcon-1024.png" Resources/AppIcon.png
cp "$TMP/MenuBarIcon-256.png" Resources/MenuBarIcon.png
ls -lh Resources/AppIcon.icns Resources/AppIcon.png Resources/MenuBarIcon.png
