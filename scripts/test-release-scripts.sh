#!/usr/bin/env bash
# Tests for the release scripts. Exits 0 when every case passes.
#
#   scripts/test-release-scripts.sh
set -euo pipefail
cd "$(dirname "$0")/.."

CHECK="scripts/check-release-tag.sh"
PACKAGE="scripts/package-release.sh"
PASS=0
FAIL=0
WORK_DIR=""
MOUNT_POINT=""

pass() { PASS=$((PASS + 1)); }
fail() {
  FAIL=$((FAIL + 1))
  echo "FAIL: $1" >&2
}

# expect_ok <tag> <app-version> <version> <prerelease>
expect_ok() {
  local out
  if out="$(bash "$CHECK" "$1" "$2" 2>/dev/null)" &&
    [[ "$out" == "$(printf 'version=%s\nprerelease=%s' "$3" "$4")" ]]; then
    pass
  else
    fail "tag '$1' with app '$2' should be ok (version=$3, prerelease=$4), got: ${out:-<none>}"
  fi
}

# expect_fail <tag> <app-version>
expect_fail() {
  if bash "$CHECK" "$1" "$2" >/dev/null 2>&1; then
    fail "tag '$1' with app '$2' should be rejected"
  else
    pass
  fi
}

cleanup() {
  if [[ -n "$MOUNT_POINT" ]]; then
    hdiutil detach "$MOUNT_POINT" -quiet >/dev/null 2>&1 || true
  fi
  if [[ -n "$WORK_DIR" ]]; then
    rm -rf "$WORK_DIR"
  fi
}
trap cleanup EXIT

# Packaging case: builds a stub signed bundle, then checks the four assets.
# Darwin only, since it needs codesign, ditto and hdiutil.
case_package() {
  if [[ "$(uname)" != "Darwin" ]]; then
    echo "skip: packaging case needs macOS"
    return 0
  fi

  WORK_DIR="$(mktemp -d)"
  local app="$WORK_DIR/src/Cornix Ghost.app"
  local out="$WORK_DIR/out"
  local tag=v0.0.0-test
  local base="cornix-ghost-$tag-macos-universal"

  mkdir -p "$app/Contents/MacOS"
  printf '#!/bin/sh\necho stub\n' >"$app/Contents/MacOS/CornixGhost"
  chmod +x "$app/Contents/MacOS/CornixGhost"
  cat >"$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>CornixGhost</string>
  <key>CFBundleIdentifier</key><string>app.cornix.ghost.test</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.0.0</string>
  <key>CFBundleVersion</key><string>1</string>
</dict>
</plist>
PLIST
  codesign --force --sign - "$app" >/dev/null

  if ! bash "$PACKAGE" "$tag" "$app" "$out" >/dev/null 2>&1; then
    fail "package-release.sh failed for stub bundle"
    return 0
  fi

  local name
  for name in "$base.zip" "$base.dmg" "$base.zip.sha256" "$base.dmg.sha256"; do
    [[ -f "$out/$name" ]] || fail "missing asset $name"
  done

  if (cd "$out" && shasum -a 256 -c "$base.zip.sha256" >/dev/null &&
    shasum -a 256 -c "$base.dmg.sha256" >/dev/null); then
    pass
  else
    fail "checksum files do not verify"
  fi

  local unzipped="$WORK_DIR/unzipped"
  mkdir -p "$unzipped"
  ditto -x -k "$out/$base.zip" "$unzipped"
  if codesign --verify --deep --strict "$unzipped/Cornix Ghost.app" 2>/dev/null; then
    pass
  else
    fail "zip lost the code signature"
  fi

  MOUNT_POINT="$WORK_DIR/mnt"
  mkdir -p "$MOUNT_POINT"
  hdiutil attach "$out/$base.dmg" -readonly -nobrowse -noautoopen -mountpoint "$MOUNT_POINT" -quiet
  if [[ -d "$MOUNT_POINT/Cornix Ghost.app" && -L "$MOUNT_POINT/Applications" ]]; then
    pass
  else
    fail "dmg lacks Cornix Ghost.app or the Applications link"
  fi
  hdiutil detach "$MOUNT_POINT" -quiet
  MOUNT_POINT=""
}

expect_ok v0.1.0 0.1.0 0.1.0 false
expect_ok v0.1.0-rc.1 0.1.0 0.1.0-rc.1 true
expect_fail v0.2.0 0.1.0
expect_fail v1.0 1.0.0
expect_fail 0.1.0 0.1.0
expect_fail v01.0.0 1.0.0
expect_fail v0.1.0+b 0.1.0

case_package

echo "release script tests: $PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
