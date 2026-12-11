#!/usr/bin/env bash
# Tests for the release scripts. Exits 0 when every case passes.
#
#   scripts/test-release-scripts.sh
set -euo pipefail
cd "$(dirname "$0")/.."

CHECK="scripts/check-release-tag.sh"
PASS=0
FAIL=0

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

expect_ok v0.1.0 0.1.0 0.1.0 false
expect_ok v0.1.0-rc.1 0.1.0 0.1.0-rc.1 true
expect_fail v0.2.0 0.1.0
expect_fail v1.0 1.0.0
expect_fail 0.1.0 0.1.0
expect_fail v01.0.0 1.0.0
expect_fail v0.1.0+b 0.1.0

echo "release script tests: $PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
