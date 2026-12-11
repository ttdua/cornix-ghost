#!/usr/bin/env bash
# Packages the built app into release assets: a zip and a dmg, each with a .sha256 file.
#
#   scripts/package-release.sh <tag> [app-path] [out-dir]
#
# Defaults: app-path "build/Cornix Ghost.app", out-dir "build/release".
# Writes cornix-ghost-<tag>-macos-universal.{zip,dmg} and "<asset>.sha256" into out-dir.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -lt 1 || $# -gt 3 ]]; then
  echo "usage: $0 <tag> [app-path] [out-dir]" >&2
  exit 1
fi

TAG="$1"
APP="${2:-build/Cornix Ghost.app}"
OUT="${3:-build/release}"

TAG_PATTERN='^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?$'
if [[ ! "$TAG" =~ $TAG_PATTERN ]]; then
  echo "error: tag '$TAG' is not a valid release tag" >&2
  exit 1
fi
if [[ ! -d "$APP" ]]; then
  echo "error: app bundle '$APP' not found; run scripts/build-app.sh first" >&2
  exit 1
fi

BASE="cornix-ghost-$TAG-macos-universal"
ZIP="$OUT/$BASE.zip"
DMG="$OUT/$BASE.dmg"

mkdir -p "$OUT"
rm -f "$ZIP" "$DMG" "$ZIP.sha256" "$DMG.sha256"

# ditto keeps the code signature and resource forks; zip would drop them.
ditto -c -k --keepParent "$APP" "$ZIP"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
STAGE="$WORK_DIR/stage"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/$(basename "$APP")"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Cornix Ghost" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

for asset in "$ZIP" "$DMG"; do
  name="$(basename "$asset")"
  (cd "$OUT" && shasum -a 256 "$name" >"$name.sha256")
done

echo "Packaged $BASE.zip and $BASE.dmg in $OUT"
