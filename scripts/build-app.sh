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

# One build per architecture, joined with lipo: unlike `--arch a --arch b` this needs no full Xcode.
SLICES=()
for arch in arm64 x86_64; do
  swift build -c release --triple "$arch-apple-macosx"
  SLICES+=("$(swift build -c release --triple "$arch-apple-macosx" --show-bin-path)/CornixGhost")
done
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
UNIVERSAL="$WORK_DIR/CornixGhost"
lipo -create "${SLICES[@]}" -output "$UNIVERSAL"

APP="build/Cornix Ghost.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$UNIVERSAL" "$APP/Contents/MacOS/CornixGhost"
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
