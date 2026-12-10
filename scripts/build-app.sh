#!/usr/bin/env bash
# Builds a universal (Apple silicon + Intel) release and wraps it in "build/Cornix Ghost.app".
#
#   scripts/build-app.sh [version] [build-number]
#
# Signing: ad-hoc (`codesign --sign -`).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-0.0.0-dev}"
BUILD_NUMBER="${2:-1}"
ARCHS=(--arch arm64 --arch x86_64)

swift build -c release "${ARCHS[@]}"
BIN_DIR="$(swift build -c release "${ARCHS[@]}" --show-bin-path)"

APP="build/Cornix Ghost.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/CornixGhost" "$APP/Contents/MacOS/CornixGhost"
cp Resources/Info.plist "$APP/Contents/Info.plist"
[[ -f Resources/AppIcon.icns ]] && cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP/Contents/Info.plist"

codesign --force --sign - "$APP"

echo "Built $APP ($VERSION, $(lipo -archs "$APP/Contents/MacOS/CornixGhost"))"
