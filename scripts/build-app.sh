#!/usr/bin/env bash
# Builds an arm64-only (Apple silicon) release and wraps it in "build/Cornix Ghost.app".
#
#   scripts/build-app.sh [version] [build-number]
#
# Signing: ad-hoc (`codesign --sign -`).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="${1:-0.0.0-dev}"
BUILD_NUMBER="${2:-1}"

TRIPLE=arm64-apple-macosx
swift build -c release --triple "$TRIPLE"
BINARY="$(swift build -c release --triple "$TRIPLE" --show-bin-path)/CornixGhost"

APP="build/Cornix Ghost.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/CornixGhost"
cp Resources/Info.plist "$APP/Contents/Info.plist"
if [[ ! -f Resources/AppIcon.icns ]]; then
  echo "error: Resources/AppIcon.icns is missing; run scripts/render-icon.sh first" >&2
  exit 1
fi
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" "$APP/Contents/Info.plist"

codesign --force --sign - "$APP"

echo "Built $APP ($VERSION, $(lipo -archs "$APP/Contents/MacOS/CornixGhost"))"
